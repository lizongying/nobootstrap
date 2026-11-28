# movedVar 数据流 Fact 重构 Spec

## Why

当前 movedVar 状态用「函数级单一全局位图」（编译期 `movedVarBitset` + 运行时 `movedBitmapBase` 单一 alloca 原地改写）表达，存在三类易错与缺口：
1. `expr.go` 的 `generateIfExpression` 手工保存/恢复 `outBindState` 快照、手工做并集合并（`-2 uncertain` +「不清旧 bit」例外），逻辑脆弱。
2. `detectBranchMoveToOut` 需 AST 预扫描决定是否分配位图，与实际控制流割裂。
3. **循环体不快照 move 状态**：`generateForStatement` 既不保存也不恢复 `outBindState`/`movedVarBitset`，循环内 move 跨迭代污染（已知缺口）。
4. move、retInit、out-binding 三类数据流状态各维护一套快照，重复且易不一致。

改为 CFG 驱动的数据流分析（每 BasicBlock 携带 Fact、前驱汇合执行 meet 算子）后，分支/嵌套/循环/break/continue/return 一律由 CFG 边与 meet 统一处理，消除全部手工快照与合并。

## What Changes

- 引入显式 CFG（BasicBlock 图：label、前驱、后继、终结符）作为每函数的数据流载体
- 每个 BasicBlock 携带 Fact 包，三类状态在同一 CFG 上流转：
  - `MovedFact`（must-moved 集，bitset over heapVarIndex）：**交集 meet**（全部路径 move 才标记 moved）
  - `InitFact`（must-assigned out 参数集）：交集 meet
  - `OutBindFact`（每个 out 参数当前绑定 var，或 ⊥=无绑定 / ⊤=不确定）：相同→保留，不同→⊤
- 编译期交集 must-analysis 把每个 var 在每个 free 点归类为：**must-moved**（静态跳过 free）/ **must-not-moved**（静态 free）/ **may-moved**（运行时检查）
- **may-moved 运行时位图改为 SSA 值**：move 发生块产出 `new = old | (1<<idx)`；join 处 `phi` 合并各前驱位图值；free 点 load 该 SSA 值检查 bit。**消除单一 alloca 原地改写 + 手工快照/恢复**
- 移除 `detectBranchMoveToOut` AST 预扫描（数据流自然识别 may-moved）
- 移除 `outBindState` 的 `-2 uncertain` 状态与「不清旧 bit」例外（meet 的 ⊤ 不确定语义取代）
- 移除 `generateIfExpression` 内手工 `savedOutBindState`/`thenOutBindState` 快照与合并循环
- 循环：CFG 回边参与不动点迭代，循环体内 move 在循环头 meet 为 may-moved（除非循环前已 must-moved），正确处理 0 次 vs N 次迭代
- break/continue/return 作为 CFG 边（→ loop.exit / loop.step / func.exit），其 Fact 沿边流转到汇合点
- **BREAKING**（编译器内部）：`Generator` 的 `movedVarBitset`/`movedBitmapBase`/`hasBranchMove`/`outBindState`/`bitmapCount` 字段被 CFG+Fact 结构取代

## Impact

- Affected specs: fix-mem-safety-issues、fix-remaining-mem-leaks（行为不变，实现路径替换）、nolang-memory skill 文档（move 追踪机制章节需同步更新）
- Affected code:
  - `src/build/llvm/generator.go`（Generator 字段：移除 `movedVarBitset`/`movedBitmapBase`/`hasBranchMove`/`outBindState`/`bitmapCount`/`outputParamOrder` 保留，新增 CFG/Fact 结构）
  - `src/build/llvm/stmt.go`（`emitHeapFree`、`handleMoveToOut`、`handleMoveLocal`、`detectBranchMoveToOut`、`markMovedVar`/`unmarkMovedVar`/`isMovedVar`、`emitSetMovedBitIR`/`emitClearMovedBitIR`、`emitBitCheckFree`、`generateFunctionDefinition`、`freeOldHeapValue`、`generateForStatement`/`generateRangeFor`）
  - `src/build/llvm/expr.go`（`generateIfExpression` 移除手工 outBindState 快照/合并；`ConditionalExpression`）
  - 新增 `src/build/llvm/dataflow.go`（CFG 构造 + 数据流框架：meet/transfer/不动点）

## ADDED Requirements

### Requirement: 显式 CFG 构造
每个函数在函数体生成阶段同步构建显式 BasicBlock 图，每个 BasicBlock 记录 label、前驱列表、后继列表、终结符类型（br/cond_br/ret）。CFG 边覆盖 if/else、循环（cond/body/step/end + 回边）、break/continue、early return、ConditionalExpression。

#### Scenario: if/else CFG
- **WHEN** 生成 `if cond { then } else { else }`
- **THEN** then 块与 else 块的前驱均为 cond 块，后继均为 if.end 汇合块；汇合块前驱 = [then尾, else尾]

#### Scenario: 循环 CFG 含回边
- **WHEN** 生成 `for ... { body }`
- **THEN** for.body 的后继包含 for.step，for.step 的后继包含 for.cond（回边）；for.cond 后继 = [for.body, for.end]

#### Scenario: break/continue/return 边
- **WHEN** body 内含 break/continue/return
- **THEN** break → 当前最内层 for.end，continue → for.step，return → func.exit，对应 Fact 沿这些边流转

### Requirement: MovedFact 交集 meet 数据流
对每函数跑前向数据流：`IN[B] = ∩ OUT[P]`（P∈preds(B)），`OUT[B] = transfer(IN[B], B 内 move 语句)`。transfer 规则：`out = x`（确定性）→ 加 x；out 重绑定（`out=x; out=y`，同块确定性）→ 移除 x 加 y；局部 move `b=a` → 加 a。循环回边参与不动点迭代至收敛。

#### Scenario: 两分支同 move → must-moved
- **WHEN** `if c { out = x } else { out = x }`，汇合后函数结尾
- **THEN** x 在结尾 IN 为 must-moved（两路径都 move）→ 静态跳过 free，无运行时检查

#### Scenario: 条件 move → may-moved
- **WHEN** `if c { out = x }`（仅 then move），汇合后函数结尾
- **THEN** x 在结尾为 may-moved（部分路径 move）→ 结尾生成运行时位图 bit 检查：bit=1 跳过 free，bit=0 free

#### Scenario: 循环内 move → may-moved
- **WHEN** `for i <- [0..n) { if c { out = x } }`，循环后函数结尾
- **THEN** 回边不动点收敛后，x 在结尾为 may-moved（循环 0 次未 move / ≥1 次可能 move）→ 运行时位图检查

#### Scenario: 无 move → must-not-moved
- **WHEN** 函数内无任何 `out = ident` / 局部 move
- **THEN** 所有堆 var 在结尾为 must-not-moved → 静态 free，不分配运行时位图

### Requirement: may-moved 运行时位图作 SSA 值
仅当存在 may-moved var 时启用运行时位图。位图是 SSA 值（i64 或多块 i64 struct），按 CFG 流转：move 块 `bm.new = or bm.in, (1<<idx)`；join 块 `bm = phi [bm.then, then], [bm.else, else]`；函数 entry 初始化为 0。free 点 `load`/`phi` 拿到当前路径位图值检查 bit。不再使用单一 alloca 原地 load/or/store。

#### Scenario: 条件 move 位图 PHI
- **WHEN** `if c { out = x }` 结尾检查 x
- **THEN** then 块产出 `bm.then = or bm.entry, (1<<x)`，else 块 `bm.else = bm.entry`，结尾 `bm = phi [bm.then, then], [bm.else, else]`，检查 x bit

#### Scenario: 循环回边位图 PHI
- **WHEN** 循环体内 move，回边回到 for.cond
- **THEN** for.cond 处位图 `phi [bm.entry, preheader], [bm.body, for.step]`，循环后结尾拿到反映实际迭代次数的位图值

### Requirement: 消除手工 outBindState 快照与合并
`generateIfExpression` 不再手工保存/恢复/合并 `outBindState`。out 绑定状态由 `OutBindFact` 数据流自动处理：join 处两分支绑定相同→保留，不同→⊤（不确定）。⊤ 绑定后续重绑定时不清除旧 var 的 bit（等价取代原 `-2` +「不清旧 bit」例外），由运行时位图在 free 点判定。

#### Scenario: 两分支绑不同 out
- **WHEN** `if c { out = x } else { out = y }`
- **THEN** 汇合后 OutBindFact[out] = ⊤；x、y 均为 may-moved → 各自运行时位图检查；无手工快照代码

### Requirement: 消除 detectBranchMoveToOut 预扫描
不再 AST 预扫描决定位图分配。是否分配运行时位图由数据流结果决定：存在任一 may-moved var → 启用运行时位图 SSA 值；否则纯静态。

#### Scenario: 无分支 move 不分配位图
- **WHEN** `out = x`（不在分支）
- **THEN** 数据流判定 x 为 must-moved → 静态跳过 free，不分配运行时位图（与原行为一致）

### Requirement: 统一三类数据流状态
move（MovedFact）、retInit（InitFact）、out-binding（OutBindFact）三类状态在同一 CFG、同一不动点框架内流转，各自 transfer + meet，不再维护三套独立快照。retInit 的运行时位图同样改为 SSA 值 PHI 合并（取代 `retInitBitmapVar` 单 alloca）。

#### Scenario: retInit 数据流
- **WHEN** out 参数在部分路径显式赋值
- **THEN** must-assigned → 不补零；must-not-assigned → 补零；may-assigned → 运行时位图检查后按 bit 决定补零

### Requirement: 循环 move 状态正确
循环体内 move 不再跨迭代污染。回边不动点 + 运行时位图 PHI 保证：迭代 0 次时未 move 的 var 被 free，迭代 ≥1 次已 move 的 var 跳过 free。

#### Scenario: 循环内条件 move 不泄漏不 double-free
- **WHEN** `for i <- [0..n) { if i == k { out = x } }`，n、k 运行时
- **THEN** 若迭代命中 k → x 跳过 free（out 拿到有效 data）；若未命中 → x 在结尾 free；无 double-free、无泄漏

## MODIFIED Requirements

### Requirement: 函数结尾释放（emitHeapFree）
`emitHeapFree` 按（函数结尾块的）Fact 决策每个堆 var：must-moved 跳过、must-not-moved 静态 free、may-moved 生成运行时位图 bit 检查。决策依据从「单一全局位图/编译期位图」改为「该 free 点所在块的 Fact」。

### Requirement: 重新赋值释放旧值（freeOldHeapValue）
`freeOldHeapValue` 按当前程序点的 Fact 决策旧值：must-moved 跳过、must-not-moved free、may-moved 运行时位图检查。不再查全局 `movedVarBitset`。

### Requirement: mem-safety 测试套件全绿
`tests/mem-safety/` 全部测试在重构后仍退出码 0、无 IR 错误、无 segfault、无新增泄漏（`leaks` 工具基线不退化）。

## REMOVED Requirements

### Requirement: 单一全局 movedVar 位图
**Reason**: 改为 CFG 数据流 Fact + may-moved 运行时位图 SSA 值，单一 alloca 原地改写位图被取代。
**Migration**: `movedVarBitset`/`movedBitmapBase`/`bitmapCount`/`hasBranchMove` 字段删除；`markMovedVar`/`unmarkMovedVar`/`isMovedVar`/`emitSetMovedBitIR`/`emitClearMovedBitIR`/`emitBitCheckFree` 改写或由数据流框架替换；`detectBranchMoveToOut` 删除；`outBindState` 的 `-2` 语义与手工快照代码删除。

### Requirement: outBindState 手工快照与合并
**Reason**: 由 `OutBindFact` 数据流 meet 自动处理。
**Migration**: `generateIfExpression` 的 `savedOutBindState`/`thenOutBindState` 及合并循环删除；`handleMoveToOut` 内「不清旧 bit」例外由 OutBindFact ⊤ 语义统一表达。
