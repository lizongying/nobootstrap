# 修复 async-shared-race.no 运行时 segfault Spec

## Why
`tests/mem-safety/async-shared-race.no` 运行时 segfault。根因：`run f-async(shared)` 将调用端堆变量（`[]i64`）的指针直接打包进 args 结构传给异步任务，调用端与子任务共享同一 `data` 指针，在 `awy` 前后形成数据竞争（同时修改 `shared[0]`），导致未定义行为（segfault）。先前 `fix-mem-safety-issues` spec 仅消除了 IR 编译错误，运行时 segfault 未修复。本 spec 通过为 `run` 参数强制所有权隔离（深拷贝堆数据）从根本消除数据竞争。

## What Changes
- 修改 `prepareAsyncCall`（`src/build/llvm/expr.go`）：对堆拥有型别参数（`%vec`/`%str-long`/`%arr`/用户结构体）执行深拷贝，将源变量数据复制到独立的新缓冲区，把新缓冲区指针（而非源变量指针）存入 args 结构
- 异步任务接收独立副本，调用端与子任务互不共享堆数据，消除数据竞争
- 非堆拥有型别参数（i64/f64/bool 等纯量）保持现有行为（值拷贝，无共享）
- 非 Identifier 参数（字面量、表达式）保持现有行为（`generateCallArg` 已分配独立 temp 缓冲区，无共享）

## Impact
- Affected specs:
  - `refactor-async-to-event-loop`（async 机制设计，本 spec 在其基础上补强所有权隔离）
  - `fix-mem-safety-issues`（先前仅修复编译错误，本 spec 修复运行时 segfault）
- Affected code:
  - `src/build/llvm/expr.go`（`prepareAsyncCall` 参数打包逻辑）
- 不影响：
  - `generateFutureCreation`（共用 `prepareAsyncCall`，future 创建同样受益于所有权隔离）
  - `awaitFutureCall`（同步执行 future，参数深拷贝使其同样安全）
- 测试影响：
  - `async-shared-race.no` 输出合法整数（999 或 100）而非 segfault
  - `async-module-awy.no`、`async-str-result.no`、`async-str-stress.no` 不回归

## 设计决策

### 深拷贝而非同步原语
选择深拷贝而非 mutex/atomic，因为：
1. Nolang 是无栈协程单线程模型（`refactor-async-to-event-loop`），本无真正并发；数据竞争源于堆指针共享
2. 深拷贝在编译期完成，无运行时同步开销
3. 与 Nolang 现有所有权模型一致（局部变量间 `b = a` 已用深拷贝，`vec.push` 已用深拷贝）
4. spec 明确提到"为 run 参数强制所有权隔离（深拷贝）"是可接受方向

### 克隆副本的释放策略
克隆副本由 wrapper 函数所有。当前实现中 args 结构与 result buffer 本就未释放（pre-existing leak，本 spec 不处理）。克隆副本同样不在 wrapper 内释放，避免：
- 误释放被 async 函数 move 到 out 参数的堆数据（UAF）
- 引入新的 move 追踪复杂度

克隆副本的内存泄漏与现有 args/result 泄漏一致，作为已知问题留待后续 spec 处理（如新增 `nolang_async_task_destroy` 在 awy 取回结果后释放 args/克隆参数）。

### 仅对 Identifier 堆参数深拷贝
`generateCallArg` 对非 Identifier 参数（字面量、表达式）已分配独立 temp 缓冲区（`alloca`/`malloc`），无共享问题。仅 Identifier 参数返回源变量地址（`g.varAddr(name)`），存在共享。因此深拷贝仅对 Identifier + 堆拥有型别触发。

## ADDED Requirements

### Requirement: run 参数堆数据所有权隔离
`run f-async(args)` 中，若参数为堆拥有型别（`%vec`/`%str-long`/`%arr`/用户结构体）的 Identifier 引用，编译器 SHALL 在打包参数时对该参数执行深拷贝，使异步任务获得独立数据副本。

#### Scenario: 共享数组修改无数据竞争
- **WHEN** 执行
  ```
  shared []i64 = [1, 2, 3]
  task = run modify-async(shared)
  shared[0] = 100
  out = awy task
  ```
- **THEN** `modify-async` 接收 `shared` 的独立副本，`v[0] = 999` 修改副本而非原数组
- **AND** 调用端 `shared[0] = 100` 修改原数组，不影响副本
- **AND** `out = awy task` 返回 999（副本修改后的值）或 100（取决于子任务是否在 `shared[0]=100` 前完成），但**不 segfault**
- **AND** 程序输出一个合法整数后正常退出（退出码 0）

#### Scenario: str 参数深拷贝
- **WHEN** 执行 `task = run process-async(my-str)` 其中 `my-str` 是 `str` 变量
- **THEN** 异步任务接收 `my-str` data 的独立副本（malloc + memcpy）
- **AND** 调用端对 `my-str` 的后续修改/释放不影响异步任务

#### Scenario: 纯量参数不深拷贝
- **WHEN** 执行 `task = run calc-async(x, y)` 其中 `x`/`y` 是 `i64`/`f64`/`bool`
- **THEN** 参数按现有行为传递（指针指向调用端变量），无深拷贝开销
- **AND** 纯量无堆数据，无数据竞争风险

#### Scenario: 字面量/表达式参数不深拷贝
- **WHEN** 执行 `task = run f-async([1, 2, 3])` 或 `task = run f-async(a + b)`
- **THEN** `generateCallArg` 已为表达式分配独立 temp 缓冲区，无需额外深拷贝
- **AND** 行为与现有实现一致

### Requirement: 异步任务参数独立性
异步任务执行期间，其参数数据 SHALL 不被调用端修改或释放。

#### Scenario: 调用端在 awy 前修改变量
- **WHEN** 调用端在 `run` 后、`awy` 前修改源变量
- **THEN** 异步任务的参数副本不受影响（独立 data 指针）
- **AND** 异步任务读取/修改的是副本数据

#### Scenario: 调用端在 awy 前释放变量
- **WHEN** 调用端在 `run` 后、`awy` 前对源变量重新赋值（触发 `freeOldHeapValue`）
- **THEN** 异步任务的参数副本不受影响（独立 data，源变量 free 不影响副本）

## MODIFIED Requirements

### Requirement: async-shared-race.no 运行时行为
`tests/mem-safety/async-shared-race.no` SHALL 编译通过并运行时输出一个合法整数（999 或 100），不 segfault，退出码 0。

**先前行为**（`fix-mem-safety-issues` 后）：编译通过但运行时 segfault（数据竞争 UB）。
**修改后行为**：编译通过，运行时输出合法整数，无 segfault。

## REMOVED Requirements
无
