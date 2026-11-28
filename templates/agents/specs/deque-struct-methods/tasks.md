# deque 结构体方法化 - The Implementation Plan (Decomposed and Prioritized Task List)

## [x] Task 1: 定义 deque 结构体并更新文件头部注释

- **Priority**: high
- **Depends On**: None
- **Description**:
  - 在 `deque.no` 文件开头定义 `deque` 结构体，包含 `buf []i64`、`cap i64`、`head i64`、`tail i64` 四个字段
  - 更新文件头部注释，说明新的结构体+方法使用方式
  - 更新用法示例，展示如何创建 deque 实例并调用方法
- **Acceptance Criteria Addressed**: AC-1, AC-10
- **Test Requirements**:
  - `programmatic` TR-1.1: `no vet src/std/deque.no` 无错误
  - `human-judgement` TR-1.2: 文件注释清晰，用法示例正确，与标准库其他模块风格一致
- **Notes**: 结构体字段顺序建议：buf, cap, head, tail

## [x] Task 2: 重构 push-front 和 push-back 为方法

- **Priority**: high
- **Depends On**: Task 1
- **Description**:
  - 将 `push-front` 函数转为 `deque.push-front` 方法
  - 将 `push-back` 函数转为 `deque.push-back` 方法
  - 方法体内通过 `.buf`、`.cap`、`.head`、`.tail` 访问字段
  - 方法直接修改 `.head` / `.tail`，不需要返回 new-head, new-tail
- **Acceptance Criteria Addressed**: AC-2, AC-3
- **Test Requirements**:
  - `programmatic` TR-2.1: `no vet src/std/deque.no` 无错误
  - `programmatic` TR-2.2: 方法逻辑与原函数等价（循环缓冲区算法不变）
- **Notes**: 满队列时保持原行为（不操作，直接返回）

## [x] Task 3: 重构 pop-front 和 pop-back 为方法

- **Priority**: high
- **Depends On**: Task 2
- **Description**:
  - 将 `pop-front` 函数转为 `deque.pop-front` 方法
  - 将 `pop-back` 函数转为 `deque.pop-back` 方法
  - 返回弹出的元素值，直接修改 `.head` / `.tail`
- **Acceptance Criteria Addressed**: AC-4, AC-5
- **Test Requirements**:
  - `programmatic` TR-3.1: `no vet src/std/deque.no` 无错误
  - `programmatic` TR-3.2: 空队列时返回 0，不修改 head/tail（与原行为一致）
- **Notes**: 空队列行为保持不变

## [x] Task 4: 重构 peek-front 和 peek-back 为方法

- **Priority**: high
- **Depends On**: Task 3
- **Description**:
  - 将 `peek-front` 函数转为 `deque.peek-front` 方法
  - 将 `peek-back` 函数转为 `deque.peek-back` 方法
  - 返回元素值和 ok bool，不修改队列状态
- **Acceptance Criteria Addressed**: AC-6, AC-7
- **Test Requirements**:
  - `programmatic` TR-4.1: `no vet src/std/deque.no` 无错误
  - `programmatic` TR-4.2: 不修改 .head 和 .tail（只读操作）
- **Notes**: 空队列时 ok=false，val=0

## [x] Task 5: 重构 size、empty、clear 为方法

- **Priority**: high
- **Depends On**: Task 4
- **Description**:
  - 将 `deque-size` 函数转为 `deque.size` 方法
  - 将 `deque-empty` 函数转为 `deque.empty` 方法
  - 将 `clear` 函数转为 `deque.clear` 方法
- **Acceptance Criteria Addressed**: AC-8
- **Test Requirements**:
  - `programmatic` TR-5.1: `no vet src/std/deque.no` 无错误
  - `programmatic` TR-5.2: size 返回 tail - head，empty 返回 tail <= head
- **Notes**: 方法命名去掉 deque- 前缀，因为已经是 deque 的方法了

## [x] Task 6: 完整验证与编译测试

- **Priority**: high
- **Depends On**: Task 5
- **Description**:
  - 运行 `make no` 重新编译 no 二进制
  - 运行 `no vet src/std/` 确保整个标准库无错误
  - 运行 `go test ./...` 确保所有 Go 层测试通过
  - 验证重构后代码风格与 str.no、arr.no、vec.no 等模块一致
- **Acceptance Criteria Addressed**: AC-9, AC-10
- **Test Requirements**:
  - `programmatic` TR-6.1: `make no` 编译成功
  - `programmatic` TR-6.2: `no vet src/std/` 无错误
  - `programmatic` TR-6.3: `go test ./...` 全部通过
  - `human-judgement` TR-6.4: 代码风格与标准库其他模块一致
- **Notes**: 这是最终验证步骤
