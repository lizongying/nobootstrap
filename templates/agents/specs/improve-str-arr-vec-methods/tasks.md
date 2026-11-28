# Tasks

## Phase 1: Bug 修复（P0，必须先做以建立正确基线）

- [x] Task 1: 修复 `[]t.reverse` 缺失赋值 bug（vec.no:157-169）
  - [x] SubTask 1.1: 在 `[]t.reverse` 循环体中补回 `.[i] = .[j]` 赋值，删除两个无效裸表达式 `i` 与 `.[j]`（同时避免 `n = .len` 局部变量以规避预存在的 vec 方法代码生成 bug，改用 `j = .len - 1` 内联）
  - [x] SubTask 1.2: 在 tests/vec-test.no（新建）中添加 reverse 测试：4 元素、3 元素、空切片、单元素
  - [x] SubTask 1.3: 运行 `./bin/no run tests/vec-test.no` 验证反转结果正确（输出 4 3 2 1 / 3 2 1 / empty ok / 42）

- [x] Task 2: 修复 `str.to-f32` 裸 `f` 表达式语义不明（str.no:787）
  - [x] SubTask 2.1: 改为 `f == nil -> { val = nil; return }` 或 `f == err -> { val = err; return }` 显式错误传播
  - [x] SubTask 2.2: 在 tests/strconv.no 补充 `'abc'.to-f32()` 与 `'3.14'.to-f32()` 测试

- [x] Task 3: 修复 `str.from-hex` 奇数长度静默忽略（str.no:1097-1113）
  - [x] SubTask 3.1: 在函数开头检查 `.len % 2 != 0 -> { out = err('odd-length hex string'); return }`
  - [x] SubTask 3.2: 在 tests/strconv.no 补充 `'abc'.from-hex()`（应 err）与 `'6162'.from-hex()`（应 ok([0x61, 0x62])）测试

- [x] Task 4: 修复 `str.index-from` 负数 from 处理不一致（str.no:93-118）
  - [x] SubTask 4.1: 将空 target 分支前的 `from < 0 -> from = 0` clamp 提到所有分支之前
  - [x] SubTask 4.2: 在 tests/str-test.no 补充 `index-from('l', -1)` 等测试

- [x] Task 5: 优化 `str.replace-str` 性能（str.no:1175-1193）
  - [x] SubTask 5.1: 将循环拼接 `val = val - new - parts[i]` 改为 `val = parts.join(new)`
  - [x] SubTask 5.2: 确认 tests/replace.no 与 replace2.no 仍通过

## Phase 2: str 方法补全

- [x] Task 6: 新增 str.eq-full 全等比较方法
  - [x] SubTask 6.1: 在 str.no 实现 `str.eq-full = (b str) (yes bool)`，比较长度后逐字节比较
  - [x] SubTask 6.2: 在 tests/str-test.no 添加测试用例

- [x] Task 7: 新增 str.rindex 与 str.rindex-from 反向查找
  - [x] SubTask 7.1: 实现 `str.rindex = (target str) (pos i64)`，从末尾向前查找
  - [x] SubTask 7.2: 实现 `str.rindex-from = (target str, from i64) (pos i64)`
  - [x] SubTask 7.3: 添加测试覆盖：找到、未找到、from 边界

- [x] Task 8: 新增 str.replace-n 限定次数替换
  - [x] SubTask 8.1: 实现 `str.replace-n = (old str, new str, n i64) (val str)`，n <= 0 不替换
  - [x] SubTask 8.2: 添加测试：n=1、n=0、n 大于实际匹配数

- [x] Task 9: 新增 str.split-n 限定次数分割
  - [x] SubTask 9.1: 实现 `str.split-n = (sep str, maxsplit i64) (out []str)`
  - [x] SubTask 9.2: 添加测试

- [x] Task 10: 新增 str.lines 按行分割
  - [x] SubTask 10.1: 实现 `str.lines = () (out []str)`，支持 \n 与 \r\n
  - [x] SubTask 10.2: 添加测试：纯 \n、\r\n 混合、末尾换行

- [x] Task 11: 新增 str.to-hex 十六进制编码
  - [x] SubTask 11.1: 实现 `str.to-hex = () (out str)`，每字节转两个十六进制字符
  - [x] SubTask 11.2: 添加测试：'abc'→'616263'、空串、含 0x00/0xFF

- [x] Task 12: 新增 str.at 安全索引
  - [x] SubTask 12.1: 实现 `str.at = (i i64) (val ?byte)`，越界返回 nil
  - [x] SubTask 12.2: 添加测试：正常索引、负数、越界

## Phase 3: vec 方法补全

- [x] Task 13: 新增 vec.insert 指定位置插入
- [x] Task 14: 新增 vec.remove 删除并返回
- [x] Task 15: 新增 vec.index-of 查找索引
- [x] Task 16: 新增 vec.first / vec.last / vec.at 安全访问
- [x] Task 17: 新增 vec.swap 交换
- [x] Task 18: 新增 vec.max / vec.min / vec.sum 聚合
- [x] Task 19: 新增 vec.truncate 与 vec.extend
- [x] Task 20: 新增 vec.to-str 字符串表示

## Phase 4: arr 方法补全与 API 统一

- [x] Task 21: 改造 `[n]t.contains` 返回类型为 bool（BREAKING）
  - [x] SubTask 21.1: arr.no 中 `[n]t.contains` 已返回 bool，使用 `==` 比较
  - [x] SubTask 21.2: vet 检查 src/std 与 tests 无类型错误
  - [x] SubTask 21.3: `./bin/no vet ./src/std` 通过

- [x] Task 22: 改造 arr 比较方法使用运算符
  - [x] SubTask 22.1: `[n]t.eq` 使用 `!=` 判断不等
  - [x] SubTask 22.2: `[n]t.index-of` 使用 `==`
  - [x] SubTask 22.3: `[n]t.max`/`min`/`sort-asc`/`sort-desc` 使用 `<`/`>`/`<=`/`>=`
  - [x] SubTask 22.4: `./bin/no vet ./src/std` 通过

- [x] Task 23: 新增 arr.swap / arr.count / arr.at / arr.to-str
  - [x] SubTask 23.1: 实现 `[n]t.swap = (i i64, j i64)`（arr.no:159-165）
  - [x] SubTask 23.2: 实现 `[n]t.count = (val t) (cnt i64)`（arr.no:167-175）
  - [x] SubTask 23.3: 实现 `[n]t.at = (i i64) (val ?t)`（arr.no:177-186）
  - [x] SubTask 23.4: 实现 `[n]t.to-str = () (out str)`（arr.no:188-205）
  - [x] SubTask 23.5: 在 tests/arr-test.no 添加测试

## Phase 5: 测试补齐与最终验证

- [x] Task 24: 新建 tests/arr-test.no 覆盖所有 arr 方法
  - [x] SubTask 24.1: 覆盖 len/clone/eq/fill/reverse/contains/to-vec/max/min/sum/index-of/last/first/sort-asc/sort-desc/swap/count/at/to-str
  - [ ] SubTask 24.2: 运行 `./bin/no run tests/arr-test.no` 全部通过 — **BLOCKED**：`[n]t.clone` 方法中 `[0..n)` 循环上界 n 未被泛型替换，导致 LLVM IR 生成空值 `store i64 , i64*` 错误

- [x] Task 25: 新建 tests/vec-test.no 覆盖所有 vec 方法
  - [x] SubTask 25.1: 覆盖所有 vec 方法
  - [x] SubTask 25.2: 运行 `./bin/no run tests/vec-test.no` 全部通过

- [x] Task 26: 扩充 tests/str-test.no 覆盖新增 str 方法
  - [x] SubTask 26.1: 覆盖 eq-full/rindex/rindex-from/replace-n/split-n/lines/to-hex/at
  - [x] SubTask 26.2: 运行 `./bin/no run tests/str-test.no` 全部通过

- [ ] Task 27: 最终验证
  - [x] SubTask 27.1: `make no` 编译成功
  - [x] SubTask 27.2: `./bin/no vet ./src/std/str.no` 无错误
  - [x] SubTask 27.2b: `./bin/no vet tests/str-test.no` 无错误
  - [x] SubTask 27.2c: `./bin/no vet ./src/std/vec.no` 无错误
  - [x] SubTask 27.2d: `./bin/no vet tests/vec-test.no` 无错误
  - [x] SubTask 27.3a: `./bin/no run tests/vec-test.no` 全部通过
  - [x] SubTask 27.3b: `./bin/no run tests/str-test.no` 全部通过
  - [ ] SubTask 27.3c: `./bin/no run tests/arr-test.no` 全部通过 — **BLOCKED**：同 Task 24.2
  - [ ] SubTask 27.4: `make package` 构建交付物成功 — 依赖 27.3c

## Phase 6: 编译器 Bug 修复（阻塞 Phase 5）

- [ ] Task 28: 修复 `[n]t.clone` 方法循环上界 n 替换 bug
  - [ ] SubTask 28.1: 调试 `src/build/transpiler.go` 中 `cloneAndSubstitute` 函数对 `[0..n)` range 表达式中标识符 `n` 的替换逻辑
  - [ ] SubTask 28.2: 确认 `substituteExpr`/`substituteRange` 正确处理 range 表达式中的泛型参数标识符
  - [ ] SubTask 28.3: 运行 tests/arr-clone-method.no 验证 clone 输出正确（b[0]=1, b[1]=2, b[2]=3）
  - [ ] SubTask 28.4: 运行 `./bin/no run tests/arr-test.no` 全部通过

# Task Dependencies
- Task 28 须先于 Task 24.2 / Task 27.3c 完成
- Task 27.4 依赖 Task 27.3c
- 其余 Phase 1-4 任务已完成
