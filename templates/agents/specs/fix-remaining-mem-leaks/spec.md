# 剩余内存泄漏修复 Spec

## Why
前一轮修复（fix-mem-safety-issues）解决了 9 个崩溃/编译失败类问题。全面审计发现仍有 2 个内存安全问题：临时字符串拼接结果未绑定变量时泄漏（系统性，循环中每次迭代泄漏），以及非 async 上下文的 task args/result 仍用 alloca 存在潜在 UAF 风险。需修复以达到真正的内存安全。

## What Changes
- 引入「语句级临时堆对象释放」机制：在每条语句结束时释放该语句产生的未绑定变量的临时堆对象（str concat/sprintf/format/repeat 等结果）
- 临时对象追踪：在表达式求值时识别产生临时 %str-long* 指针的寄存器模式（%concat.result.*/%sprintf.val.*/%nfmt.concat.result.*/%repeat.result.* 等），注册到语句级临时列表
- 区分可释放与不可释放：malloc 产生的临时 buffer 可 free；字符串字面量（%str-longlit.*）指向常量区不可 free
- async 非 coro 上下文：`allocForCoro` 始终用 malloc（移除 coroInAsyncFunc 分支），awy 时 free；未 awy 的 task 在函数返回前安全清理

## Impact
- Affected specs: fix-mem-safety-issues（补充剩余 2 个问题）、refactor-async-to-event-loop（async 上下文调整）
- Affected code:
  - `src/build/llvm/stmt.go`（generateStatement 语句结束释放临时、generateLet 临时追踪、allocForCoro 调用方）
  - `src/build/llvm/expr.go`（generateStrConcat/generateStrRepeat/generateSprintf 等临时结果标记、allocForCoro 改用 malloc）
  - `src/build/llvm/generator.go`（如需新增临时追踪字段）

## ADDED Requirements

### Requirement: 语句级临时堆对象释放
每条语句执行结束时，该语句产生的未绑定变量的临时堆对象（str concat/sprintf/format/repeat 等结果）必须被释放。

#### Scenario: 字符串拼接作为函数参数
- **WHEN** 执行 `print('item' + i.to-str())` 且拼接结果未绑定变量
- **THEN** print 读取拼接结果后，语句结束前释放 malloc 的 data buffer
- **AND** 循环 1000 次不累积泄漏

#### Scenario: 字符串拼接作为语句表达式
- **WHEN** 执行 `'hello' + ' world'`（整条语句是表达式语句）
- **THEN** 语句结束前释放拼接结果

#### Scenario: 字符串字面量不被 free
- **WHEN** 临时值是字符串字面量（%str-longlit.*）或绑定到变量
- **THEN** 不释放（字面量指向常量区，绑定变量由 heapVars 管理）

#### Scenario: 拼接结果绑定变量
- **WHEN** 执行 `s = 'a' + 'b'`
- **THEN** 拼接结果由 s 的 heapVars 追踪管理，语句结束不重复 free

### Requirement: async 非 coro 上下文安全分配
非 async 上下文（普通函数调用 run）中，task/args/result 必须用堆分配，避免栈 alloca 逃逸。

#### Scenario: 未 awy 的 task 安全
- **WHEN** 在普通函数中 `task = run f-async(args)` 后未 awy 即返回
- **THEN** task 的 args/result 在堆上，函数返回后不成为悬垂指针
- **AND** 未 awy 的 task 在函数返回前被安全清理（free args/result，task 指针从全局队列移除或标记可回收）

## MODIFIED Requirements

### Requirement: mem-safety 测试套件全部真正修复
`tests/mem-safety/` 目录下所有测试不仅退出码 0，且经源码审计确认泄漏/UAF 问题被真正修复（非仅"不崩溃"）。

## REMOVED Requirements
无
