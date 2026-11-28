# Tasks

- [ ] Task 1: 复现 segfault 并确认根因
  - [ ] SubTask 1.1: 运行 `bin/no run tests/mem-safety/async-shared-race.no` 复现 segfault（确认退出码非 0，输出 segfault 或无输出）
  - [ ] SubTask 1.2: 用 `NOLANG_KEEP_IR=1 bin/no run tests/mem-safety/async-shared-race.no` 保留 IR，提取 .ll 文件
  - [ ] SubTask 1.3: 检查 IR 中 `prepareAsyncCall` 生成的参数打包代码，确认 `shared` 的 `%vec*` 指针被直接存入 args 结构（无深拷贝），调用端与 wrapper 共享同一 data 指针
  - [ ] SubTask 1.4: 确认根因为数据竞争（非 coro 机制 bug）：coro_state 字段索引正确，resume 控制流正确，segfault 纯由共享 data 并发修改导致

- [ ] Task 2: 实现 run 参数堆数据深拷贝
  - [ ] SubTask 2.1: 在 `src/build/llvm/expr.go` 的 `prepareAsyncCall` 中，参数打包循环内，对每个 `argExpr` 判断是否为 `*parser.Identifier` 且 `g.varTypes[name]` 为堆拥有型别（`isHeapOwningType`）
  - [ ] SubTask 2.2: 对堆拥有型别 Identifier 参数：用 `allocForCoro` 分配新缓冲区（coro 上下文用 malloc，同步上下文用 alloca），调用 `emitDeepClone(sb, srcPtr, dstPtr, llvmType, elemType)` 从源变量深拷贝到新缓冲区
  - [ ] SubTask 2.3: 用新缓冲区指针替换 `generateCallArg` 返回的源变量指针，存入 args 结构
  - [ ] SubTask 2.4: 非堆拥有型别（纯量）与非 Identifier 参数保持现有 `generateCallArg` 行为
  - [ ] SubTask 2.5: 确保 `elemType` 正确获取：从 `g.arrayElemTypes[name]` 取 vec/arr 元素类型；`%str-long` 用 `"i8"`；用户结构体用 `""`（emitDeepClone 内部处理）

- [ ] Task 3: 构建并验证修复
  - [ ] SubTask 3.1: 运行 `make no` 重新构建编译器，确认构建成功
  - [ ] SubTask 3.2: 运行 `bin/no run tests/mem-safety/async-shared-race.no`，确认输出合法整数（999 或 100），无 segfault，退出码 0

- [ ] Task 4: 回归验证其他 async 测试
  - [ ] SubTask 4.1: 运行 `bin/no run tests/mem-safety/async-module-awy.no`，确认通过无回归
  - [ ] SubTask 4.2: 运行 `bin/no run tests/mem-safety/async-str-result.no`，确认输出 `hello from async` 等预期值
  - [ ] SubTask 4.3: 运行 `bin/no run tests/mem-safety/async-str-stress.no`，确认循环 100 次无 segfault
  - [ ] SubTask 4.4: 运行 `bin/no run tests/mem-safety/async-alloca-escape.no`，确认无回归

- [ ] Task 5: 全量回归与 vet
  - [ ] SubTask 5.1: 遍历 `tests/mem-safety/*.no` 全部运行，确认无新 segfault 或编译错误
  - [ ] SubTask 5.2: 运行 `bin/no vet` 确认无新错误
  - [ ] SubTask 5.3: 运行 `make lsp` 确认 LSP 构建成功

# Task Dependencies
- Task 1 独立（诊断）
- Task 2 依赖 Task 1（确认根因后实现修复）
- Task 3 依赖 Task 2（修复后构建验证）
- Task 4 依赖 Task 3（修复生效后回归 async 测试）
- Task 5 依赖 Task 4（全量回归）

# 备注
- 修改源码后必须 `make no` 重新构建
- 不要用 ffi
- `as` 关键字只用于 ffi
- 只修改必要的代码（`prepareAsyncCall` 参数打包逻辑）
- 克隆副本的释放不在本 spec 范围（与现有 args/result 泄漏一致，留待后续 spec）
