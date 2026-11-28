- [x] map str 值类型推断修复：`m [str]str` 的 `v = m.get('k')` 中 v 推断为 %str-long，无 `store i64 %str-long-val` 类型错误
- [x] map-tombstone.no 编译通过并运行正确
- [x] minimal-option-str.no 编译通过并运行正确
- [x] minimal-str-map.no 编译通过并运行正确
- [x] minimal-str-map2.no 编译通过并运行正确
- [x] option-str-match.no 编译通过并运行正确
- [x] coro_state init 局部变量名唯一：无 `multiple definition of local value 'init.task.gep'` 错误
- [x] async-shared-race.no 编译通过（IR 错误消除）
- [x] awy str 结果控制流修复：无 `br label %s1`（s1 非 basic block）错误
- [x] awy str 结果所有权修复：任务函数释放不影响调用端结果
- [x] async-str-result.no 编译通过并输出 hello from async / world from local / 3 / 10 20 30 / done
- [x] async-str-stress.no 循环 100 次无 segfault，输出 ok 0..99 + done
- [x] tests/mem-safety/*.no 全部通过（退出码 0，无 IR 错误，无 segfault）
- [x] `bin/no vet` 无新错误
- [x] `cd src && go test ./build/llvm/... ./parser/... ./lexer/...` 通过
- [x] `make lsp` 构建成功

# 备注
- async-shared-race.no 通过 run 参数深拷贝消除数据竞争 segfault，输出 999（无 UB）
- 全部 29 个 mem-safety 测试通过，vet/go test/lsp 均通过
