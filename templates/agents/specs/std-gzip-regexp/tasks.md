# 标准库优化 - gzip 和 regexp 实现 - The Implementation Plan (Decomposed and Prioritized Task List)

## [x] Task 1: 研究现有 builtin 模式

- **Priority**: high
- **Depends On**: None
- **Description**:
  - 深入研究 `src/builtin/os.go` 和 `src/builtin/vec.go`，理解 ForwardFunc 的完整注册模式
  - 理解 BuiltinMethod 结构体、参数类型映射、LLVM 代码生成方式
  - 理解 Go 层如何接收 Nolang 参数并返回结果
- **Acceptance Criteria Addressed**: 所有 AC
- **Test Requirements**:
  - `human-judgement` TR-1.1: 理解 BuiltinMethod 的完整生命周期（注册、查找、调用）
  - `human-judgement` TR-1.2: 理解参数和返回值的类型转换机制
- **Notes**: 这是后续所有任务的基础

## [x] Task 2: 创建 src/builtin/gzip.go

- **Priority**: high
- **Depends On**: Task 1
- **Description**:
  - 创建 `src/builtin/gzip.go` 文件
  - 注册 `gzip-compress` 和 `gzip-decompress` 两个 ForwardFunc
  - `gzip-compress(data []byte, n i64)` 返回 `(out []byte, out-n i64)`
  - `gzip-decompress(data []byte, n i64)` 返回 `(out []byte, out-n i64)`
  - 底层调用 Go 的 `compress/gzip` 包
- **Acceptance Criteria Addressed**: AC-1, AC-2, AC-7, AC-8
- **Test Requirements**:
  - `programmatic` TR-2.1: `go test ./src/builtin/...` 通过
  - `programmatic` TR-2.2: 压缩后的数据可被标准 gzip 工具解压
- **Notes**: 需要处理输出缓冲区的动态分配

## [x] Task 3: 创建 src/builtin/regexp.go

- **Priority**: high
- **Depends On**: Task 1
- **Description**:
  - 创建 `src/builtin/regexp.go` 文件
  - 注册 `regexp-match`、`regexp-find`、`regexp-find-all`、`regexp-replace` ForwardFunc
  - `regexp-match(pattern str, text str)` 返回 `(matched bool)`
  - `regexp-find(pattern str, text str)` 返回 `(match str, found bool)`
  - `regexp-find-all(pattern str, text str)` 返回 `(matches []str, count i64)`
  - `regexp-replace(pattern str, text str, repl str)` 返回 `(result str)`
  - 底层调用 Go 的 `regexp` 包
- **Acceptance Criteria Addressed**: AC-3, AC-4, AC-5, AC-6, AC-7, AC-8
- **Test Requirements**:
  - `programmatic` TR-3.1: `go test ./src/builtin/...` 通过
  - `programmatic` TR-3.2: 正则匹配结果与 Go regexp 包一致
- **Notes**: `regexp-find-all` 返回 `[]str` 需要特殊处理

## [x] Task 4: 创建 src/std/archive/gzip.no

- **Priority**: high
- **Depends On**: Task 2
- **Description**:
  - 创建 `src/std/archive/gzip.no` 文件
  - 添加文件头部注释和用法示例
  - 声明 `gzip-compress` 和 `gzip-decompress` 函数（注释说明为 build-in）
  - 保持与 tar.no、zip.no 一致的风格
- **Acceptance Criteria Addressed**: AC-1, AC-2, AC-7
- **Test Requirements**:
  - `programmatic` TR-4.1: `./bin/no vet src/std/archive/gzip.no` 无错误
  - `human-judgement` TR-4.2: 注释清晰，用法示例正确
- **Notes**: 参考 str.no 中 build-in 函数的注释风格

## [x] Task 5: 创建 src/std/regexp.no

- **Priority**: high
- **Depends On**: Task 3
- **Description**:
  - 创建 `src/std/regexp.no` 文件
  - 添加文件头部注释和用法示例
  - 声明 `regexp-match`、`regexp-find`、`regexp-find-all`、`regexp-replace` 函数
  - 保持与其他标准库模块一致的风格
- **Acceptance Criteria Addressed**: AC-3, AC-4, AC-5, AC-6, AC-7
- **Test Requirements**:
  - `programmatic` TR-5.1: `./bin/no vet src/std/regexp.no` 无错误
  - `human-judgement` TR-5.2: 注释清晰，用法示例正确
- **Notes**: 参考 str.no 的注释风格

## [x] Task 6: 完整编译验证

- **Priority**: high
- **Depends On**: Task 2, Task 3, Task 4, Task 5
- **Description**:
  - 运行 `make no` 重新编译 no 二进制
  - 运行 `./bin/no vet src/std/` 确保整个标准库无错误
  - 运行 `go test ./...` 确保所有 Go 层测试通过
- **Acceptance Criteria Addressed**: AC-7, AC-8
- **Test Requirements**:
  - `programmatic` TR-6.1: `make no` 编译成功
  - `programmatic` TR-6.2: `no vet src/std/` 无错误
  - `programmatic` TR-6.3: `go test ./...` 全部通过
- **Notes**: 最终验证步骤
