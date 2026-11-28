# 内存安全问题修复 Spec

## Why
`tests/mem-safety/` 套件中 9 个测试当前无法通过（编译/IR 错误或运行时 segfault），阻塞内存安全验证。这些测试覆盖三类根因：map str 值类型推断错误、coro_state 初始化变量名冲突、awy 取回 str/堆结果的控制流与所有权错误。需修复这些 bug 使全部 mem-safety 测试通过。

## What Changes
- 修复 map 值类型为 str/option-str 时，`v = m.get('k')` 中 `v` 的类型推断（应为 str-long 而非 i64），消除 `store i64 %str-long-val, i64* %v` 类型不匹配
- 修复 coro.go 中 `%init.task.gep` / `%init.awaited.gep` / `%init.state.gep` 等硬编码局部名称的重复定义问题，改为带 coro 编号或 tmpIdx 的唯一名称
- 修复 `s = awy task` 取回 str/堆结果时的控制流错误（`br label %s1` 指向变量而非 label）
- 修复 awy 取回 str/堆结果的悬空指针（任务函数 emitHeapFree 释放后调用端拿到失效 data），结果需深拷贝到调用端
- 如需调整标准库函数以配合修复（例如 map 的 get 返回类型标注），允许调整

## Impact
- Affected specs: refactor-async-to-event-loop（async 实现，本 spec 修复其当前 bug，不改变设计）
- Affected code:
  - `src/build/llvm/expr.go`（IndexExpression 对 map/vec str 元素的类型推断、awy 结果控制流与所有权）
  - `src/build/llvm/coro.go`（coro_init 局部变量名唯一化）
  - `src/build/llvm/stmt.go`（awy 结果变量类型追踪、map get 调用端类型推断）
  - `src/std/collection/*.no`（若需调整 map get 等方法的类型标注）

## ADDED Requirements

### Requirement: map str 值类型正确推断
当 map 值类型为 str（`m [str]str`）或 option-str（`m [str]?str`）时，`v = m.get('k')` 的 `v` 必须被推断为 str-long（或 option）类型，而非 i64。

#### Scenario: map str get 赋值
- **WHEN** 执行 `m [str]str = {}; m.init(); m.put('k','v'); v = m.get('k')`
- **THEN** `v` 的 LLVM 类型为 `%str-long`，生成的 IR 为 `store %str-long %val, %str-long* %v`，无类型不匹配错误
- **AND** `v` 可被后续 `print(v)` 正确读取为字符串

#### Scenario: map option-str get
- **WHEN** 执行 `v = m.get('k')` 后 `v: { ok -> ...; nil -> ... }`
- **THEN** option match 能正确分支，无 IR 类型错误

### Requirement: coro_state 初始化局部变量名唯一
coro_init.N 函数内的所有 SSA 局部变量名必须唯一，不得出现 `multiple definition of local value` 错误。

#### Scenario: async 函数含 run/awy
- **WHEN** 编译含 async 函数并使用 `run f-async()` / `awy task` 的代码
- **THEN** 生成的 `@coro_init.N` 函数内 `%init.state.gep`、`%init.task.gep`、`%init.awaited.gep`、`%init.<param>.gep`、`%init.<local>.gep` 均唯一定义
- **AND** 编译通过，无 `multiple definition` IR 错误

### Requirement: awy str/堆结果安全取回
`awy task` 取回 str/vec/struct 等堆结果时，调用端必须获得独立的所有权，且控制流正确。

#### Scenario: awy str 结果赋值
- **WHEN** 执行 `task = run str-producer-async(); s = awy task`
- **THEN** awy 完成后控制流跳转到合法 basic block label（非变量名）
- **AND** `s` 持有独立的 str 数据（深拷贝或所有权转移），任务函数释放不影响 `s`
- **AND** `print(s)` 输出正确字符串，无 segfault

#### Scenario: 循环中重复 awy
- **WHEN** 在循环中 `i <- [0..100): { task = run f-async(); s = awy task; ... }`
- **THEN** 每次迭代的 awy 结果独立，无累积 UAF 或 segfault
- **AND** 循环正常完成输出

## MODIFIED Requirements

### Requirement: mem-safety 测试套件全部通过
`tests/mem-safety/` 目录下所有 `.no` 测试文件必须能被 `bin/no run` 成功执行（退出码 0，无 IR 错误，无 segfault），输出符合预期。

## REMOVED Requirements
无（本 spec 仅修复 bug，不移除功能）
