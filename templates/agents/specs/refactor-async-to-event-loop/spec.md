# 无栈协程（状态机变换）Spec v2

## Why
原 pthread 多线程实现存在内存安全问题（栈 alloca 逃逸、数据竞争、awy 结果泄漏）。改用无栈协程（编译器状态机变换）：async 函数被变换为可恢复的状态机结构体，无独立栈，从根本上消除栈逃逸问题。模块级代码（隐式 main）含 awy 时自动包装为 async 入口，由事件循环驱动。

## What Changes
- **BREAKING**：`-async` 函数经编译器状态机变换为 `%coro_state.N` 结构体 + `@coro_resume.N` 函数，无独立栈
- **BREAKING**：`run f-async(args)` 创建状态机实例入就绪队列，不再创建线程
- **BREAKING**：`awy task` 检查 done，未完成则当前协程 yield（设 state 并 return）
- **BREAKING**：模块级代码含 `awy` 时，编译器自动包装为 async 入口，main 由事件循环启动
- 删除 pthread 依赖
- `%task` 类型重定义为 `{ i8* coro_state_ptr, i8* result_ptr, i1 done }`
- awy 结果堆数据通过 trackLocalHeapVar 追踪
- 新增 `std/async` 模块：事件循环、定时器、IO 多路复用、任务调度

## 核心设计：状态机变换

### async 函数变换
编译器将 `-async` 后缀函数 `f-async(params) (out T)` 变换为：

1. **状态机结构体** `%coro_state.N`：
   - `i32 state` — 当前执行状态（0=初始，1..M=各 awy 挂起点之后，-1=完成）
   - 所有局部变量提升为字段（含参数、out 参数）
   - result buffer 内嵌

2. **resume 函数** `@coro_resume.N(%coro_state.N* %cs)`：
   ```
   entry:
     %state = load i32, i32* getelementptr(%coro_state.N, %cs, 0, 0)
     switch i32 %state, label %s0 [ i32 1, label %s1; i32 2, label %s2; ... ]
   s0:  ; 从函数开头执行到第一个 awy
     ... 原函数代码 ...
     ; 遇到 awy task:
     ; 检查 task.done，未完成则:
     store i32 1, i32* ... ; 设 state=1
     ret void  ; yield
   s1:  ; 第一个 awy 之后继续
     ... 继续原函数代码 ...
   ```

3. **完成处理**：函数执行完毕时 `store i32 -1, ...`（设 done），唤醒等待者

### run 生成
`run f-async(args)` 生成：
- `alloca %coro_state.N`，初始化 state=0，存参数
- 构造 `%task = { coro_state_ptr, result_ptr, done=0 }`
- 调用 `@nolang_async_enqueue(%task)` 入就绪队列
- 返回 %task

### awy 生成
`awy task` 生成（在 async 函数内）：
- 检查 task.done
- done=1：直接 load result
- done=0：`store i32 N, ...`（设当前 state），`call @nolang_async_wait(%task)`（注册等待），`ret void`（yield）
- 事件循环在 task 完成后重新 enqueue 当前协程，resume 时跳到 sN 继续

### 模块级 awy 自动包装
编译器检测模块级代码（隐式 main）含 `awy`：
- 将模块级代码包装为一个匿名 async 函数
- main 入口调用 `@nolang_async_run()` 启动事件循环
- 事件循环执行该匿名协程直到完成

## Impact
- Affected specs: `add-async-await`（原始 pthread 实现）
- Affected code:
  - `src/build/llvm/expr.go` — run/awy 代码生成重写
  - `src/build/llvm/stmt.go` — async 函数状态机变换、模块级 awy 检测
  - `src/build/llvm/generator.go` — %task 类型重定义
  - `src/build/llvm/decl.go` — 删除 pthread，新增事件循环原语
  - `src/build/builder.go` — 删除 -lwinpthread
  - `src/std/async/` — 新增异步标准库

## ADDED Requirements

### Requirement: async 函数状态机变换
`-async` 后缀函数 SHALL 被编译器变换为状态机结构体 + resume 函数。

#### Scenario: 无 awy 的 async 函数
- **WHEN** 函数 `f-async() (out str) { out = "hello" }` 无 awy
- **THEN** 生成 `%coro_state.f` 结构体（含 state、out 字段）和 `@coro_resume.f` 函数，resume 一次即完成

#### Scenario: 含 awy 的 async 函数
- **WHEN** 函数 `g-async() (out str) { h = run f-async(); r = awy h; out = r }` 含 1 个 awy
- **THEN** 生成状态机，state=0 执行到 awy 前，state=1 执行 awy 后到结束，awy 未完成时 yield

### Requirement: run 创建状态机实例
`run f-async(args)` SHALL 创建状态机实例并入就绪队列。

#### Scenario: 基本异步调用
- **WHEN** 用户编写 `h = run fetch-async(url)`
- **THEN** alloca 状态机结构体，初始化 state=0，存参数，入队，返回 %task

### Requirement: awy yield/resume
`awy task` SHALL 在 task 未完成时 yield 当前协程。

#### Scenario: awy 未完成 task
- **WHEN** `r = awy h` 且 h 未完成
- **THEN** 设当前 state=N，注册等待 h，ret void（yield）；h 完成后当前协程被重新入队，resume 跳到 sN 继续

#### Scenario: awy 已完成 task
- **WHEN** `r = awy h` 且 h 已完成
- **THEN** 直接 load result，不 yield

### Requirement: 模块级 awy 自动包装
模块级代码（隐式 main）含 awy 时，编译器 SHALL 自动包装为 async 入口并由事件循环驱动。

#### Scenario: 模块级 awy
- **WHEN** 模块级代码含 `h = run f-async(); r = awy h; print(r)`
- **THEN** 编译器将模块级代码包装为匿名 async 函数，main 调用 `@nolang_async_run()` 启动事件循环执行该协程

#### Scenario: 模块级无 awy
- **WHEN** 模块级代码不含 awy
- **THEN** 正常同步执行，不启动事件循环

### Requirement: %task 类型
`%task` SHALL 为 `{ i8* coro_state_ptr, i8* result_ptr, i1 done }`。

### Requirement: awy 结果堆数据追踪
awy 返回堆类型时 SHALL 通过 trackLocalHeapVar 追踪。

### Requirement: std/async 事件循环
标准库 SHALL 提供 `std/async` 模块。

#### Scenario: async-run 启动事件循环
- **WHEN** 调用 `async-run()`
- **THEN** 循环调度就绪队列中的协程 resume，直到全部完成

#### Scenario: time-sleep-async
- **WHEN** 协程内调用 `time-sleep-async(ms)`
- **THEN** 注册定时器，yield，到期后重新入队

#### Scenario: net-read-async
- **WHEN** 协程内调用 `net-read-async(fd, buf, len)`
- **THEN** 注册 fd 到 poll/epoll，yield，就绪后恢复

#### Scenario: task-yield / task-spawn
- **WHEN** 调用 `task-yield()` 或 `task-spawn(fn)`
- **THEN** yield 让出 / 创建新协程入队

## REMOVED Requirements

### Requirement: pthread 连结
**Reason**: 无栈协程不需要线程
**Migration**: 无需链接

### Requirement: ucontext 协程
**Reason**: 改用编译器状态机变换，无独立栈
**Migration**: 无需 ucontext/fiber

### Requirement: 多线程并发语义
**Reason**: 单线程协程无竞态
**Migration**: 删除 `async-shared-race.no`
