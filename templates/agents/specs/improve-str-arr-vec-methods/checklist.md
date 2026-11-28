# Checklist

## Phase 1: Bug 修复验证
- [x] `[]t.reverse` 修复后对 `[1,2,3,4]` 正确返回 `[4,3,2,1]`
- [x] `[]t.reverse` 对奇数长度 `[1,2,3]` 正确返回 `[3,2,1]`
- [x] `[]t.reverse` 对空切片与单元素切片无越界
- [x] `str.to-f32('abc')` 返回 err 而非对未定义值调用 f64-to-f32
- [x] `str.to-f32('3.14')` 返回 ok 近似值
- [x] `str.from-hex('abc')` 返回 err（奇数长度）
- [x] `str.from-hex('6162')` 返回 ok([0x61, 0x62])
- [x] `str.index-from('hello', 'l', -1)` 返回 2（负数 from 被 clamp）
- [x] `str.replace-str` 改用 `[]str.join` 后输出与原实现一致

## Phase 2: str 新增方法验证
- [x] `str.eq-full` 对相等/不等/不同长度均正确
- [x] `str.rindex` 找到最后一次出现位置，未找到返回 -1
- [x] `str.rindex-from` 支持 from 参数
- [x] `str.replace-n` n=1 只替换一次，n=0 不替换，n 大于匹配数全替换
- [x] `str.split-n` 限定分割次数正确
- [x] `str.lines` 支持 \n 与 \r\n，末尾换行不产生空行
- [x] `str.to-hex('abc')` 返回 '616263'
- [x] `str.to-hex` 处理空串与含 0x00/0xFF 字节正确
- [x] `str.at` 越界返回 nil，正常索引返回 ok(byte)

## Phase 3: vec 新增方法验证
- [x] `[]t.insert` 中间/末尾/首位插入均正确
- [x] `[]t.remove` 删除并返回正确值，越界返回 nil
- [x] `[]t.index-of` 找到返回索引，未找到返回 -1
- [x] `[]t.first`/`last` 空切片返回 nil，非空返回首尾元素
- [x] `[]t.at` 越界返回 nil
- [x] `[]t.swap` 交换后两位置元素互换
- [x] `[]t.max`/`min` 空切片返回 nil，单元素/多元素正确
- [x] `[]t.sum` 求和正确
- [x] `[]t.truncate(n)` n >= len 无操作，n < len 截断
- [x] `[]t.extend` 追加另一切片所有元素
- [x] `[]t.to-str` 输出格式如 `[1, 2, 3]`

## Phase 4: arr 方法补全与 API 统一验证
- [x] `[n]t.contains` 返回 bool 类型（非 i64）
- [x] 所有 src/std 与 tests 中 contains 调用方已同步更新
- [x] `[n]t.eq`/`index-of`/`max`/`min`/`sort-asc`/`sort-desc` 改用运算符比较
- [x] arr 比较方法对 str/struct 等非数值类型不再编译失败
- [x] `[n]t.swap` 实现完成（arr.no:159-165）
- [x] `[n]t.count` 实现完成（arr.no:167-175）
- [x] `[n]t.at` 实现完成（arr.no:177-186）
- [x] `[n]t.to-str` 实现完成（arr.no:188-205）

## Phase 5: 测试与最终验证
- [x] tests/arr-test.no 已覆盖所有 arr 方法
- [x] tests/vec-test.no 覆盖所有 vec 方法且全部通过
- [x] tests/str-test.no 覆盖所有新增 str 方法且全部通过
- [x] tests/strconv.no 补充 from-hex/to-f32 边界测试且通过
- [x] `make no` 编译成功
- [x] `./bin/no vet ./src/std/str.no` 无错误
- [x] `./bin/no vet tests/str-test.no` 无错误
- [x] `./bin/no vet ./src/std/vec.no` 无错误
- [x] `./bin/no vet tests/vec-test.no` 无错误
- [x] `./bin/no run tests/vec-test.no` 全部通过
- [x] `./bin/no run tests/str-test.no` 全部通过
- [ ] `./bin/no run tests/arr-test.no` 全部通过 — **BLOCKED**：`[n]t.clone` 中 `[0..n)` 上界 n 替换失败
- [ ] `make package` 构建交付物成功 — 依赖 arr-test.no 通过

## Phase 6: 编译器 Bug 修复（阻塞 Phase 5）
- [ ] `[n]t.clone` 方法中 `[0..n)` range 表达式的标识符 `n` 在泛型单态化时被正确替换为具体数值
- [ ] `cloneAndSubstitute` 函数对 RangeExpression 中的 Identifier 节点执行深度替换
- [ ] tests/arr-clone-method.no 运行输出 b[0]=1, b[1]=2, b[2]=3
- [ ] `./bin/no run tests/arr-test.no` 全部通过（19 个测试函数）
