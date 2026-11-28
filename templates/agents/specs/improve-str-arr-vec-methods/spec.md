# 完善 str/arr/vec 常用方法与函数 Spec

## Why
当前 Nolang 标准库的 str/arr/vec 三个核心类型方法覆盖不完整，且存在关键 bug（如 `[]t.reverse` 缺少 `.[i] = .[j]` 赋值导致反转完全失效），测试覆盖严重不足（vec 大部分方法无任何测试）。这直接影响标准库的可用性与正确性。

## What Changes
- **修复 bug**：`[]t.reverse` 缺失赋值；`str.to-f32` 裸 `f` 表达式语义不明；`str.from-hex` 奇数长度静默忽略；`str.index-from` 负数 from 处理不一致；`str.replace-str` 改用 `[]str.join` 提升性能
- **新增 str 方法**：`eq-full`、`rindex`、`rindex-from`、`replace-n`、`split-n`、`lines`、`to-hex`、`at`、`is-empty`(语义同 empty 但命名统一)
- **新增 vec 方法**：`insert`、`remove`、`index-of`、`first`、`last`、`at`、`swap`、`max`、`min`、`sum`、`truncate`、`extend`、`to-str`
- **新增 arr 方法**：`swap`、`count`、`at`、`to-str`
- **统一 API 风格**：`[n]t.contains` 返回值从 `i64` 改为 `bool`（**BREAKING**）；arr 的比较方法从减法改为 `==`/`!=` 运算符以支持非数值类型
- **补齐测试**：为所有新增方法及未覆盖的现有方法补测试用例

## Impact
- Affected specs: 无（标准库基础能力补全）
- Affected code:
  - `src/std/str.no` — 修复 bug、新增 9 个方法
  - `src/std/arr.no` — 新增 4 个方法、改造 contains 返回类型与比较实现
  - `src/std/vec.no` — 修复 reverse bug、新增 13 个方法
  - `tests/str-test.no` — 扩充测试用例
  - `tests/arr-test.no`（新建）— arr 方法测试
  - `tests/vec-test.no`（新建）— vec 方法测试
  - `tests/strconv.no` — 补充 from-hex/to-f32 等边界测试
- **BREAKING**：`[n]t.contains` 返回类型从 `i64` 变为 `bool`，使用方需同步更新

## ADDED Requirements

### Requirement: str 字符串常用方法补全
系统 SHALL 提供以下 str 方法，行为与主流语言（Go/Rust/Python）一致：
- `str.eq-full = (b str) (yes bool)` — 全等比较
- `str.rindex = (target str) (pos i64)` — 反向查找子串，未找到 -1
- `str.rindex-from = (target str, from i64) (pos i64)` — 从 from 反向查找
- `str.replace-n = (old str, new str, n i64) (val str)` — 限定替换次数，n <= 0 表示不替换
- `str.split-n = (sep str, maxsplit i64) (out []str)` — 限定分割次数
- `str.lines = () (out []str)` — 按换行符分割（支持 \n 与 \r\n）
- `str.to-hex = () (out str)` — 字节转十六进制串（from-hex 的逆运算）
- `str.at = (i i64) (val ?byte)` — 安全索引，越界返回 nil

#### Scenario: str.eq-full 全等比较
- **WHEN** 调用 `'abc'.eq-full('abc')`
- **THEN** 返回 `true`
- **WHEN** 调用 `'abc'.eq-full('abd')`
- **THEN** 返回 `false`

#### Scenario: str.rindex 反向查找
- **WHEN** 调用 `'hello world hello'.rindex('hello')`
- **THEN** 返回 `12`
- **WHEN** 调用 `'abc'.rindex('xyz')`
- **THEN** 返回 `-1`

#### Scenario: str.replace-n 限定次数
- **WHEN** 调用 `'a-b-c'.replace-n('-', '_', 1)`
- **THEN** 返回 `'a_b-c'`
- **WHEN** 调用 `'a-b-c'.replace-n('-', '_', 0)`
- **THEN** 返回 `'a-b-c'`（n <= 0 不替换）

#### Scenario: str.to-hex 十六进制编码
- **WHEN** 调用 `'abc'.to-hex()`
- **THEN** 返回 `'616263'`
- **WHEN** 调用 `'\x00\xff'.to-hex()`（空字节与 0xFF）
- **THEN** 返回 `'00ff'`

### Requirement: vec 动态数组常用方法补全
系统 SHALL 提供以下 `[]t` 方法：
- `[]t.insert = (i i64, val t)` — 在 i 位置插入，i == len 时等同 push
- `[]t.remove = (i i64) (val ?t)` — 删除 i 位置元素并返回，越界返回 nil
- `[]t.index-of = (val t) (idx i64)` — 找索引，未找到 -1
- `[]t.first = () (val ?t)` — 首元素，空返回 nil
- `[]t.last = () (val ?t)` — 尾元素，空返回 nil
- `[]t.at = (i i64) (val ?t)` — 安全索引，越界返回 nil
- `[]t.swap = (i i64, j i64)` — 交换两位置元素
- `[]t.max = () (max ?t)` — 最大值，空返回 nil
- `[]t.min = () (min ?t)` — 最小值，空返回 nil
- `[]t.sum = () (sum t)` — 求和
- `[]t.truncate = (n i64)` — 截断到 n 个元素，n >= len 时无操作
- `[]t.extend = (b []t)` — 追加另一切片所有元素
- `[]t.to-str = () (out str)` — 字符串表示（如 `[1, 2, 3]`）

#### Scenario: vec.insert 中间插入
- **WHEN** 执行 `v = [1, 2, 3]; v.insert(1, 99)`
- **THEN** `v` 变为 `[1, 99, 2, 3]`

#### Scenario: vec.remove 删除并返回
- **WHEN** 执行 `v = [1, 2, 3]; r = v.remove(1)`
- **THEN** `r` 为 `2`，`v` 变为 `[1, 3]`
- **WHEN** 执行 `v = [1, 2, 3]; r = v.remove(10)`
- **THEN** `r` 为 `nil`，`v` 不变

#### Scenario: vec.index-of 查找
- **WHEN** 调用 `[1, 2, 3].index-of(2)`
- **THEN** 返回 `1`
- **WHEN** 调用 `[1, 2, 3].index-of(99)`
- **THEN** 返回 `-1`

### Requirement: arr 定长数组常用方法补全
系统 SHALL 提供以下 `[n]t` 方法：
- `[n]t.swap = (i i64, j i64)` — 交换两位置元素
- `[n]t.count = (val t) (cnt i64)` — 统计某值出现次数
- `[n]t.at = (i i64) (val ?t)` — 安全索引，越界返回 nil
- `[n]t.to-str = () (out str)` — 字符串表示

#### Scenario: arr.swap 交换
- **WHEN** 执行 `a = [1, 2, 3]; a.swap(0, 2)`
- **THEN** `a` 变为 `[3, 2, 1]`

#### Scenario: arr.count 计数
- **WHEN** 调用 `[1, 2, 1, 3, 1].count(1)`
- **THEN** 返回 `3`

## MODIFIED Requirements

### Requirement: []t.reverse 原地反转
`[]t.reverse = ()` SHALL 正确交换所有对称位置元素，使数组完全反转。

修复前实现缺失 `.[i] = .[j]` 赋值，导致反转失效（如 `[1,2,3,4].reverse()` 错误得到 `[1,2,2,1]`）。

#### Scenario: vec.reverse 四元素反转
- **WHEN** 执行 `v = [1, 2, 3, 4]; v.reverse()`
- **THEN** `v` 变为 `[4, 3, 2, 1]`

#### Scenario: vec.reverse 奇数长度
- **WHEN** 执行 `v = [1, 2, 3]; v.reverse()`
- **THEN** `v` 变为 `[3, 2, 1]`（中间元素不动）

### Requirement: str.to-f32 浮点转换
`str.to-f32 = () (val ?f32)` SHALL 在底层 `to-f64` 返回 nil/err 时正确传播错误，而非对未定义值调用 `f64-to-f32`。

修复前第 787 行存在裸 `f` 表达式，语义不明。

#### Scenario: str.to-f32 正常转换
- **WHEN** 调用 `'3.14'.to-f32()`
- **THEN** 返回 `ok(3.14)`（f32 近似值）

#### Scenario: str.to-f32 非法输入
- **WHEN** 调用 `'abc'.to-f32()`
- **THEN** 返回 `err`

### Requirement: str.from-hex 十六进制解码
`str.from-hex = () (out ?[]byte)` SHALL 对奇数长度输入返回 `err('odd-length hex string')`，而非静默丢弃末尾字符。

#### Scenario: str.from-hex 奇数长度
- **WHEN** 调用 `'abc'.from-hex()`
- **THEN** 返回 `err`

### Requirement: str.index-from 带起点查找
`str.index-from = (target str, from i64) (pos i64)` SHALL 对负数 from 先 clamp 到 0 再查找，无论 target 是否为空。

#### Scenario: str.index-from 负数 from
- **WHEN** 调用 `'hello'.index-from('l', -1)`
- **THEN** 返回 `2`（等同 from=0）

### Requirement: str.replace-str 全量替换
`str.replace-str = (old str, new str) (val str)` SHALL 使用 `[]str.join` 实现以获得 O(n) 性能，替代当前 O(n²) 的循环拼接。

### Requirement: [n]t.contains 包含判断
`[n]t.contains = (val t) (found bool)` SHALL 返回 `bool` 类型（**BREAKING**：原返回 `i64`），并改用 `==` 运算符比较以支持非数值类型。

#### Scenario: arr.contains 返回 bool
- **WHEN** 调用 `[1, 2, 3].contains(2)`
- **THEN** 返回 `true`（bool 类型，非 i64 的 1）

### Requirement: arr 比较方法通用化
`[n]t.eq`、`[n]t.index-of`、`[n]t.max`、`[n]t.min`、`[n]t.sort-asc`、`[n]t.sort-desc` SHALL 改用 `==`、`!=`、`<`、`>` 运算符比较，以支持 str/struct 等非数值类型（与 vec.no 已有实现保持一致）。

## REMOVED Requirements
无（所有变更为新增或修改，不整体移除功能）
