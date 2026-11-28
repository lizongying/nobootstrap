# Tasks

- [x] Task 1: 修复 map str 值类型推断错误（5 个测试）
  - [x] SubTask 1.1: 定位 `v = m.get('k')` 中 v 被推断为 i64 的根因（map.get 多返回值类型传播 / IndexExpression 元素类型推断 / 调用端 varLLVMType）
  - [x] SubTask 1.2: 修复类型推断：当 map 值类型为 str/option-str 时，get 返回值和调用端变量类型正确为 %str-long/option
  - [x] SubTask 1.3: 验证 map-tombstone.no、minimal-option-str.no、minimal-str-map.no、minimal-str-map2.no、option-str-match.no 均编译通过并运行正确

- [x] Task 2: 修复 coro_state init 局部变量名冲突（async-shared-race）
  - [x] SubTask 2.1: 定位 `%init.task.gep` 重复定义的触发条件（参数名/字段名冲突 或 同函数重复生成）
  - [x] SubTask 2.2: 将 coro.go generateCoroInit 中的硬编码名称（init.state.gep/init.task.gep/init.awaited.gep）改为带 coro 编号或 tmpIdx 的唯一名称
  - [x] SubTask 2.3: 验证 async-shared-race.no 编译通过（若涉及数据竞争本身，至少消除 IR 错误；运行时行为可输出任一合法值）

- [x] Task 3: 修复 awy str/堆结果控制流与所有权（async-str-result + async-str-stress）
  - [x] SubTask 3.1: 定位 `br label %s1` 控制流错误的生成位置（generateAwaitFutureBased / generateAwaitExpression 中结果赋值后的跳转）
  - [x] SubTask 3.2: 修复控制流：awy 结果赋值后跳转到合法 basic block label，非变量名
  - [x] SubTask 3.3: 修复 str/堆结果所有权：awy 取回的堆结果深拷贝（或所有权转移）到调用端，任务函数 emitHeapFree 不影响调用端结果
  - [x] SubTask 3.4: 验证 async-str-result.no 编译通过并输出 hello from async / world from local / 3 / 10 20 30 / done
  - [x] SubTask 3.5: 验证 async-str-stress.no 循环 100 次无 segfault，输出 ok 0..99 + done

- [x] Task 4: 全量回归验证
  - [x] SubTask 4.1: 运行 `tests/mem-safety/*.no` 全部通过（退出码 0，无 IR 错误，无 segfault）
  - [x] SubTask 4.2: 运行 `bin/no vet` 无新错误
  - [x] SubTask 4.3: 运行 `cd src && go test ./build/llvm/... ./parser/... ./lexer/...` 通过
  - [x] SubTask 4.4: 运行 `make lsp` 构建成功

# Task Dependencies
- Task 1, Task 2, Task 3 相互独立，可并行
- Task 4 依赖 Task 1, 2, 3 全部完成

# 备注
- async-shared-race.no 最终通过 run 参数深拷贝（prepareAsyncCall 中对 Identifier +
  堆拥有类型参数 emitDeepClone）消除数据竞争 segfault，输出 999。
- 额外修复：coro 段标签改用 `cs.` 前缀避免与变量名冲突；generateCoroTrampoline 为
  所有 coro 函数生成 trampoline（解决非 main awy 函数无可调用包装器问题）。
