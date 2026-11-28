# Verify & Fix Nolang Stdlib/Codegen Issues (notools unblock) Spec

## Why

`/Users/lizongying/IdeaProjects/notools` 维护了一份 `NOLANG_STDLIB_ISSUES.md`，记录了在编写 Unix 命令行工具集时发现的 Nolang 编译器/标准库问题（B1–B19、N1–N8）。截至最新记录（2026-07-27 23:20，编译器 `879ff00`），仍存在多个阻塞项导致 `notools` 完整二进制无法产出。用户要求：核对这些问题是否仍然存在，若存在则修复；或在 `notools` 中做相应处理使其可用。

初步复测（当前编译器 `19091f9`，2026-07-27 16:15 构建）确认：
- **B1 `http.http-get`** 仍然编译失败（`store i64 , i64* %fmtval.39`，空操作数）—— 相对 `879ff00` 回归。
- **B19 完整 `main.no` 构建** 仍然失败（`%str-long` GEP 空指针，IR line 31729）—— 唯一阻塞全量二进制的项。
- 两者均为 codegen 生成「空操作数 IR」的同类问题。

## What Changes

- 核对 `NOLANG_STDLIB_ISSUES.md` 中 B1–B19、N1–N8 在当前编译器（`19091f9`）下的真实状态，产出更新后的状态表。
- 修复确认仍存在的 **codegen 空操作数** 类 bug（B1、B19 为最高优先级，根因相近）。
- 修复确认仍存在的其他编译器/标准库 bug（B8 DNS 运行时崩溃、B13 str 返回静默丢失、B14 fshl 旋转子表达式损坏 IR、B10 net-dial 不解析主机名等），按可行性逐项处理。
- 对于无法在编译器侧修复的项，确认 `notools` 已采用对应规避写法（W1–W9），使 `notools` 完整二进制可构建、可运行。
- 产出可工作的 `notools` 二进制（`no build notools/main.no` 成功，核心命令 smoke test 通过）。
- 更新 `NOLANG_STDLIB_ISSUES.md` 状态（标注本轮复测结论与修复标记），不删除历史记录。

### 不在本次范围
- 不重写 `notools` 已稳定可用的纯 Nolang 命令实现（echo/cat/ls/grep/hash 系列等）。
- 不变更 Nolang 语法规则（遵循「不得自行设计语法」硬约束）。
- 不删除 `NOLANG_STDLIB_ISSUES.md` 的历史段落，仅追加/更新状态。

## Impact

- 受影响代码（编译器/标准库侧，`/Users/lizongying/IdeaProjects/no`）：
  - `src/build/llvm/generator.go`、`src/build/llvm/stmt.go`、`src/build/llvm/expr.go`、`src/build/llvm/call.go` 等 codegen 核心（B1/B19 空操作数根因）。
  - `src/std/net/dns.no`、`src/std/net/net.no`（B8/B10 主机名解析）。
  - 其它经核对确认仍坏的标准库模块。
- 受影响代码（`notools` 侧，`/Users/lizongying/IdeaProjects/notools/notools`）：
  - `main.no`、`src/*.no`（规避写法已就位则不动；新发现的规避需补上）。
  - `NOLANG_STDLIB_ISSUES.md`（状态更新）。
- 受影响既有 spec：可能与 `std-net/`、`std-net-https/`、`fix-mem-safety-issues/` 有交集，本次不合并，独立推进。

## ADDED Requirements

### Requirement: 核对问题清单当前状态

系统（开发者） SHALL 在当前编译器（`19091f9`）下，对 `NOLANG_STDLIB_ISSUES.md` 中记录的 B1–B19、N1–N8 逐项进行隔离复测，并记录「已修复 / 仍存在 / 回归 / 按设计废弃」四类结论与复现命令输出摘要。

#### Scenario: 逐项复测
- **WHEN** 对每个 B/N 条目运行文档中记载的最小复现
- **THEN** 记录当前编译器下的真实状态（编译成功/失败、运行 rc、输出摘要）
- **AND** 将结论回写到 `NOLANG_STDLIB_ISSUES.md` 的「本轮复测」段落

### Requirement: 修复 codegen 空操作数类 bug（B1 / B19）

系统（编译器） SHALL 在生成 LLVM IR 时，不再产出操作数为空的 `store` / `getelementptr` / `load` 指令。B1（`http.http-get` 调用路径）与 B19（完整 `main.no` 的 `du-print`/`http-do` 模块路径）为同类问题，SHALL 一并修复。

#### Scenario: B1 http-get 可编译可运行
- **WHEN** 编译并运行最小复现（`http.http-get('http://127.0.0.1:8099/')`）
- **THEN** `no build` 成功（`opt` 阶段无 `expected value token` 错误）
- **AND** 运行时返回 `?http-response`（连接失败时为 `nil`，连接成功时含 `status-code`）

#### Scenario: B19 完整 notools 可构建
- **WHEN** 执行 `no build notools/main.no`
- **THEN** 构建成功，产出可执行二进制
- **AND** 二进制可执行 `notools echo hi`、`notools ls`、`notools md5 <file>` 等核心命令

### Requirement: 修复其它确认仍存在的编译器/标准库 bug

对于核对后确认仍存在且可在编译器/标准库侧修复的 bug（B8 DNS 运行时崩溃、B10 net-dial 不解析主机名、B13 str 返回静默丢失、B14 fshl 旋转子表达式损坏 IR、B15 传递导入不解析、B18 stdin 管道竞态等），系统 SHALL 逐项尝试根本性修复；对无法在合理范围内修复的项，SHALL 在 `notools` 侧确认规避写法已就位。

#### Scenario: B8 DNS
- **WHEN** 调用 `dns.dns-resolve('127.0.0.1')` 及主机名解析
- **THEN** 不再运行时崩溃；返回 `?str`（成功为 IP 字符串，失败为 `nil`）

#### Scenario: B13 str 返回不丢失
- **WHEN** 函数签名 `(d []byte) (out str)` 且函数体含循环/函数调用/字节移位
- **THEN** 调用方能正确收到 `out` 字符串（非空、非静默丢弃）

#### Scenario: B14 fshl 子表达式
- **WHEN** 旋转表达式 `(x << n) | (x >> (W-n))` 作为更大表达式的子表达式
- **THEN** 不再发射损坏的 `@llvm.fshl` IR；`opt` 阶段成功；运算结果正确

### Requirement: notools 可用性保障

系统 SHALL 保障 `notools` 完整二进制可构建并可执行核心命令。对于未在编译器侧修复的残留 bug，SHALL 确认 `notools` 已采用对应规避写法（W1–W9）。

#### Scenario: 完整二进制 smoke test
- **WHEN** 构建并执行 `notools <cmd>` 各核心命令
- **THEN** `echo`/`cat`/`ls`/`grep`/`wc`/`md5`/`sha256`/`base64`/`curl`(IP 字面量)/`ping`(IP 字面量) 等命令行为符合预期
- **AND** 主机名 URL / https 等受限于未修复项的命令给出优雅报错（非崩溃）

### Requirement: 更新问题文档状态

系统 SHALL 在 `NOLANG_STDLIB_ISSUES.md` 追加本轮（2026-07-28）复测与修复结论，保留历史段落不删除。

#### Scenario: 文档更新
- **WHEN** 本轮工作完成
- **THEN** 文档顶部新增「〇·七、2026-07-28 复测与修复」段落
- **AND** 各 B/N 条目在原文末追加本轮结论标记（✅/❌/⚠️）
- **AND** 历史段落（〇~〇·六）保持原样

## MODIFIED Requirements

### Requirement: `NOLANG_STDLIB_ISSUES.md` 维护

文档 SHALL 持续反映最新编译器版本下的真实状态。每次复测/修复后，在文档顶部追加新的「复测」段落并更新条目状态标记，但不重写或删除历史段落。
