# Tasks

- [x] Task 1: 实现语句级临时堆对象释放（str-concat-leak）
  - [x] SubTask 1.1: 在 Generator 中新增语句级临时堆对象列表字段（如 `stmtTemporaries []string`），在 generateStatement 入口清空
  - [x] SubTask 1.2: 在 generateStrConcat/generateStrRepeat/generateSprintf/generateNamedFormatConcat 等返回临时 %str-long* 指针时，注册到 stmtTemporaries（仅当结果未绑定变量时）
  - [x] SubTask 1.3: 在 generateStatement 返回前，对 stmtTemporaries 中的临时 %str-long* 释放其 data buffer（load data field → NULL check → free）
  - [x] SubTask 1.4: 区分可释放（malloc 产生的 %concat.result.*/%repeat.result.* 等）与不可释放（%str-longlit.* 字面量）：仅注册 malloc 产生的临时
  - [x] SubTask 1.5: 处理临时结果绑定变量的情况（s = 'a'+'b'）：s 通过 trackLocalHeapVar 追踪，临时不重复注册
  - [x] SubTask 1.6: 验证 str-concat-leak.no 循环 1000 次无累积泄漏（可用 valgrind 或观察内存增长）
  - [x] SubTask 1.7: 验证 loop-temp-leak.no、reassign-leak.no 等已通过测试不回归

- [x] Task 2: 修复 async 非 coro 上下文 alloca 逃逸（async-alloca-escape）
  - [x] SubTask 2.1: 修改 allocForCoro（expr.go 约 6253-6272），移除 coroInAsyncFunc 分支判断，始终用 malloc 分配 task/args/result
  - [x] SubTask 2.2: 在 awy 取回结果后，free task 的 args/result 堆内存
  - [x] SubTask 2.3: 在函数返回前，检测未 awy 的本地 task，安全清理（free args/result，避免悬垂指针留在全局队列）
  - [x] SubTask 2.4: 验证 async-alloca-escape.no 正常运行（输出 0）且无 UAF
  - [x] SubTask 2.5: 验证 async-module-awy.no、async-str-result.no、async-str-stress.no、async-shared-race.no 不回归

- [x] Task 3: 全量回归与性能验证
  - [x] SubTask 3.1: 运行 `tests/mem-safety/*.no` 全部通过（29/29）
  - [x] SubTask 3.2: 运行 `bin/no vet` 无新错误
  - [x] SubTask 3.3: 运行 `cd src && go test ./build/llvm/... ./parser/... ./lexer/...` 通过
  - [x] SubTask 3.4: 运行 `make lsp` 构建成功
  - [x] SubTask 3.5: 性能验证：str-concat-leak.no 循环 1000 次无累积泄漏且正常完成；str-ops.no/str-concat.no 通过（修复 sub-agent 引入的 label/类型推断/CharLiteral 回归）
  - [x] SubTask 3.6: 运行 `tests/run-test.sh` 标准库对比测试无新差异（exit=0）
  - 注：str-repeat.no/vec-test.no/map-generics.no 为预存在失败（git stash 确认非本 spec 引入，且非内存安全问题），不在本 spec 范围

# Task Dependencies
- Task 1 和 Task 2 相互独立，可并行
- Task 3 依赖 Task 1, 2 完成
