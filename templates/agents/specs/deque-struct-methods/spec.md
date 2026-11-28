# deque 结构体方法化 - Product Requirement Document

## Overview
- **Summary**: 将 `src/std/deque.no` 中的独立函数重构为结构体方法形式，定义 `deque` 结构体封装缓冲区、容量、头尾指针等状态，使双端队列的使用更加面向对象和简洁。
- **Purpose**: 解决当前用户需要手动维护 `buf`、`cap`、`head`、`tail` 四个独立变量的繁琐问题，通过结构体封装状态，方法操作自描述性更强，与标准库中 `str`、`arr`、`vec` 等模块的方法风格保持一致。
- **Target Users**: 使用 Nolang 标准库进行数据结构编程的开发者。

## Goals
- 定义 `deque` 结构体，封装 `buf`、`cap`、`head`、`tail` 字段
- 将现有独立函数全部转为 `deque` 结构体的方法
- 保持与现有功能完全等价，不改变算法逻辑
- 与标准库其他模块（str、arr、vec）的方法风格保持一致

## Non-Goals (Out of Scope)
- 不改变双端队列的循环缓冲区实现算法
- 不增加新的功能方法
- 不引入泛型支持（保持 i64 元素类型）
- 不改变内存分配模型（仍然使用用户提供的外部缓冲区）

## Background & Context
- 当前 `deque.no` 采用纯函数式风格，所有操作都需要显式传入 `buf []i64, cap i64, head i64, tail i64` 四个参数，并返回新的 `head`、`tail`
- Nolang 标准库中 `str`、`arr`、`vec` 等模块已广泛使用方法形式（如 `str.index`、`[n]t.clone`、`[]t.push`）
- 方法形式通过 `.` 隐式访问接收者字段，代码更简洁
- Nolang 结构体语法：`deque { buf []i64, cap i64, head i64, tail i64 }`
- 方法定义语法：`deque.method-name = (params) (returns) { ... }`，方法体内用 `.field` 访问字段

## Functional Requirements
- **FR-1**: 定义 `deque` 结构体，包含 `buf []i64`、`cap i64`、`head i64`、`tail i64` 四个字段
- **FR-2**: `push-front` 转为方法，从前端推入元素，更新 `.head`
- **FR-3**: `push-back` 转为方法，从后端推入元素，更新 `.tail`
- **FR-4**: `pop-front` 转为方法，从前端弹出元素并返回值，更新 `.head`
- **FR-5**: `pop-back` 转为方法，从后端弹出元素并返回值，更新 `.tail`
- **FR-6**: `peek-front` 转为方法，查看前端元素（不移除）
- **FR-7**: `peek-back` 转为方法，查看后端元素（不移除）
- **FR-8**: `deque-size` 转为方法 `size`，返回队列大小
- **FR-9**: `deque-empty` 转为方法 `empty`，判断队列是否为空
- **FR-10**: `clear` 转为方法，清空队列

## Non-Functional Requirements
- **NFR-1**: 功能等价性：重构后所有方法的行为与原函数完全一致
- **NFR-2**: `no vet src/std/` 检查通过，无新错误
- **NFR-3**: 代码风格与标准库其他模块保持一致
- **NFR-4**: 注释文档同步更新，反映新的使用方式

## Constraints
- **Technical**: 必须使用 Nolang 现有结构体和方法语法，不引入新语言特性
- **Business**: 保持向后兼容性是重要考虑（虽然当前无其他引用）
- **Dependencies**: 无外部依赖，仅依赖 Nolang 编译器本身

## Assumptions
- Nolang 结构体支持 `[]i64` 切片类型作为字段
- 方法体内可以通过 `.buf[idx]` 访问和修改缓冲区元素
- 方法体内可以直接修改 `.head`、`.tail` 等字段
- 方法可以有返回值，也可以修改接收者自身状态
- 用户使用方式：先创建 deque 结构体实例，再调用方法

## Acceptance Criteria

### AC-1: deque 结构体定义
- **Given**: Nolang 编译器支持结构体定义
- **When**: 编译 `deque.no`
- **Then**: `deque` 结构体成功定义，包含 `buf []i64`、`cap i64`、`head i64`、`tail i64` 四个字段
- **Verification**: `programmatic`
- **Notes**: 通过 `no vet src/std/deque.no` 无错误验证

### AC-2: push-front 方法
- **Given**: 一个 deque 实例，队列未满
- **When**: 调用 `push-front(val)` 方法
- **Then**: 元素被推入前端，`.head` 更新为新值，行为与原函数一致
- **Verification**: `programmatic`

### AC-3: push-back 方法
- **Given**: 一个 deque 实例，队列未满
- **When**: 调用 `push-back(val)` 方法
- **Then**: 元素被推入后端，`.tail` 更新为新值，行为与原函数一致
- **Verification**: `programmatic`

### AC-4: pop-front 方法
- **Given**: 一个非空 deque 实例
- **When**: 调用 `pop-front()` 方法
- **Then**: 返回前端元素值，`.head` 更新为新值，行为与原函数一致
- **Verification**: `programmatic`

### AC-5: pop-back 方法
- **Given**: 一个非空 deque 实例
- **When**: 调用 `pop-back()` 方法
- **Then**: 返回后端元素值，`.tail` 更新为新值，行为与原函数一致
- **Verification**: `programmatic`

### AC-6: peek-front 方法
- **Given**: 一个非空 deque 实例
- **When**: 调用 `peek-front()` 方法
- **Then**: 返回前端元素值和 ok=true，不修改队列状态
- **Verification**: `programmatic`

### AC-7: peek-back 方法
- **Given**: 一个非空 deque 实例
- **When**: 调用 `peek-back()` 方法
- **Then**: 返回后端元素值和 ok=true，不修改队列状态
- **Verification**: `programmatic`

### AC-8: size / empty / clear 方法
- **Given**: 一个 deque 实例
- **When**: 调用 `size()`、`empty()`、`clear()` 方法
- **Then**: 分别返回大小、返回是否为空、清空队列，行为与原函数一致
- **Verification**: `programmatic`

### AC-9: 编译验证通过
- **Given**: 重构后的 deque.no
- **When**: 执行 `no vet src/std/`
- **Then**: 无错误输出
- **Verification**: `programmatic`

### AC-10: 注释文档更新
- **Given**: 重构后的 deque.no
- **When**: 审阅文件头部注释和各方法注释
- **Then**: 注释反映新的结构体+方法使用方式，提供清晰的用法示例
- **Verification**: `human-judgment`

## Open Questions
- [ ] 结构体字段命名是否需要调整？例如 `buf` 是否需要叫 `data` 以与 vec/arr 保持一致？
- [ ] 是否需要提供一个创建/初始化 deque 的辅助函数（如 `deque-new`）？
