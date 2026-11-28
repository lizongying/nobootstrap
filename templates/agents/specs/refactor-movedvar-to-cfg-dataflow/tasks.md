# Tasks

- [x] Task 1: 新增 `src/build/llvm/dataflow.go` 数据流框架
  - [x] SubTask 1.1: 定义 `BasicBlock` 结构（label、preds []string、succs []string、terminator、Effects、FreeSites）
  - [x] SubTask 1.2: 定义 `FuncCFG` 结构（entry label、blocks map、Order []string 用于不动点迭代）
  - [x] SubTask 1.3: 定义 Fact 类型：`bitsetFact`（MovedFact/InitFact 通用，[]uint64）、`bindFact`（OutBindFact，[]int with bindNone/bindTop）
  - [x] SubTask 1.4: 实现前向不动点求解器 `solveBitsetForward`（meet=交集/join=并集 同时求 must 与 may）+ `solveBindForward`（相同保留/不同⊤）
  - [x] SubTask 1.5: 提供 `factAtPoint` + `classifyMoved` 返回 triMust/triMay/triMustNot 三态；11 个单元测试全绿（含循环回边、reassign 重置、mid-block 程序点）

- [x] Task 2: 函数体生成阶段同步构建 CFG
  - [x] SubTask 2.1: `Generator` 新增 `curCFG *FuncCFG` 字段；`emitLabel` 时注册 BasicBlock 并维护前驱（在生成 `br/cond_br/ret` 时记录后继 → 目标块前驱）
  - [x] SubTask 2.2: `generateIfExpression` 生成 then/else/end 时显式挂 CFG 边（cond→then, cond→else, then→end, else→end）
  - [x] SubTask 2.3: `generateForStatement`/`generateRangeFor` 挂循环 CFG 边（preheader→cond, cond→body, cond→end, body→step, step→cond 回边）
  - [x] SubTask 2.4: break→`loopExits` 栈顶 `.exit`、continue→`.step`、return→`func.exit` 挂边
  - [x] SubTask 2.5: `ConditionalExpression`（三元）挂 cond→then/else→end 边

- [ ] Task 3: MovedFact 数据流（交集 must-analysis）
  - [ ] SubTask 3.1: 实现 MovedFact transfer：扫描块内 `out = ident`/局部 move 语句，按规则更新 IN→OUT（加 src；确定性重绑定移除旧加新）
  - [ ] SubTask 3.2: 在 `generateFunctionDefinition` 函数体生成完成后调用 `solveForward` 求 MovedFact IN/OUT
  - [ ] SubTask 3.3: 识别 may-moved var 集合（任一 free 点分类为 may 的 var），决定是否启用运行时位图

- [ ] Task 4: may-moved 运行时位图作 SSA 值
  - [ ] SubTask 4.1: 启用时在 entry 块初始化位图 SSA 值为 0（i64 或多块）
  - [ ] SubTask 4.2: move 块产出 `bm.new = or bm.in, (1<<idx)`；非 move 块透传 `bm.in`
  - [ ] SubTask 4.3: join 块生成 `phi [bm.pred1, pred1], [bm.pred2, pred2], ...`；循环头 phi 含回边前驱
  - [ ] SubTask 4.4: free 点拿到当前块 IN 位图 SSA 值，生成 `and + icmp` 检查 bit（取代原 `emitBitCheckFree` 的 load alloca 路径）

- [ ] Task 5: 改写 `emitHeapFree` 与 `freeOldHeapValue`
  - [ ] SubTask 5.1: `emitHeapFree` 接收「目标块的 Fact」，按 must 跳过 / mustNot 静态 free / may 运行时位图检查 三态分发
  - [ ] SubTask 5.2: `freeOldHeapValue` 同样按当前程序点 Fact 三态分发（取代查 `movedVarBitset`/`isMovedVar`）
  - [ ] SubTask 5.3: 函数结尾块、void return 路径、early return 路径各自用对应块的 Fact

- [ ] Task 6: 移除手工 outBindState 快照与合并
  - [ ] SubTask 6.1: `generateIfExpression` 删除 `savedOutBindState`/`thenOutBindState` 及合并循环
  - [ ] SubTask 6.2: 实现 `OutBindFact` 数据流（transfer：`out=x` 设 bind[out]=x；重绑定确定性覆盖；meet：相同保留/不同⊤）
  - [ ] SubTask 6.3: `handleMoveToOut` 改为只记录 move 事实（写入 MovedFact transfer + 运行时位图 SSA），不再维护 `outBindState` 数组；⊤ 绑定重绑定时不清旧 bit 由数据流自动体现
  - [ ] SubTask 6.4: 删除 `outBindState` 字段与 `-2` 语义

- [ ] Task 7: 移除 `detectBranchMoveToOut` 预扫描与旧位图字段
  - [ ] SubTask 7.1: 删除 `detectBranchMoveToOut` 函数及其在 `generateFunctionDefinition` 的调用
  - [ ] SubTask 7.2: 删除 `hasBranchMove`/`movedVarBitset`/`movedBitmapBase`/`bitmapCount` 字段
  - [ ] SubTask 7.3: 删除/改写 `markMovedVar`/`unmarkMovedVar`/`isMovedVar`/`emitSetMovedBitIR`/`emitClearMovedBitIR`（被数据流 + SSA 位图取代）

- [ ] Task 8: 统一 InitFact（retInit）数据流
  - [ ] SubTask 8.1: `emitSetRetInitBit` 调用点改为写入 InitFact transfer + 运行时位图 SSA 值
  - [ ] SubTask 8.2: `emitRetInitZeroFill` 按目标块 InitFact 三态分发（must-assigned 跳过 / must-not 补零 / may 运行时位图检查）
  - [ ] SubTask 8.3: 删除 `retInitBitmapVar` 单 alloca，改 SSA 值 PHI 合并

- [ ] Task 9: 循环 move 状态正确性
  - [ ] SubTask 9.1: 验证回边不动点收敛（MovedFact 在循环头 = ∩{preheader OUT, body 回边 OUT}）
  - [ ] 9.2: 验证循环头位图 phi 含回边前驱，循环后结尾拿到正确迭代次数位图值
  - [ ] SubTask 9.3: 修复原循环不快照导致的跨迭代污染（move 在第 1 次迭代后不应让第 0 次迭代路径误判）

- [ ] Task 10: `generateFunctionDefinition` 编排重排
  - [ ] SubTask 10.1: 函数体生成（含 CFG 构建）→ 数据流求解（MovedFact/InitFact/OutBindFact）→ 按 Fact 回填 free/zero-fill IR
  - [ ] SubTask 10.2: 处理「函数体生成期间 move 调用点需知道位图 SSA 值名」的两阶段问题（先占位/收集，求解后回填，或先跑数据流再生成 free IR）

- [ ] Task 11: 测试与回归
  - [ ] SubTask 11.1: 新增 `tests/mem-safety/cfg-dataflow-if-branch-move.no`（条件 move + 两分支同 move）
  - [ ] SubTask 11.2: 新增 `tests/mem-safety/cfg-dataflow-loop-move.no`（循环内条件 move，0 次/命中/未命中三场景）
  - [ ] SubTask 11.3: 新增 `tests/mem-safety/cfg-dataflow-break-move.no`（break/continue + move）
  - [ ] SubTask 11.4: 新增 `tests/mem-safety/cfg-dataflow-nested.no`（嵌套 if+循环 + early return + move）
  - [ ] SubTask 11.5: 全量 `tests/mem-safety/*.no` 通过 + `leaks` 基线不退化
  - [ ] SubTask 11.6: 回归 `tests/slice1.no tests/struct.no tests/vec.no tests/move.no`、`cd src/std && ../../bin/no vet`、`cd src && go test ./build/llvm/... ./parser/... ./fmt/...`
  - [ ] SubTask 11.7: 更新 nolang-memory skill 文档 move 追踪机制章节

# Task Dependencies
- Task 2 依赖 Task 1（CFG 结构）
- Task 3、Task 6、Task 8 依赖 Task 1 + Task 2（需要 CFG）
- Task 4 依赖 Task 3（需要 may-moved 集合）
- Task 5 依赖 Task 3 + Task 4（需要 Fact 三态 + 运行时位图）
- Task 7 依赖 Task 3 + Task 4 + Task 6（旧机制被新机制完全取代后方可删）
- Task 9 依赖 Task 2 + Task 3 + Task 4
- Task 10 依赖 Task 2 + Task 3 + Task 4 + Task 5 + Task 8
- Task 11 依赖 Task 1–10
