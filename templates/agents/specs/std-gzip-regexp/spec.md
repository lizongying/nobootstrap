# 标准库优化 - gzip 和 regexp 实现 - Product Requirement Document

## Overview
- **Summary**: 为 Nolang 标准库添加 gzip 压缩/解压缩支持和正则表达式 (regexp) 支持。gzip 模块放在 `src/std/archive/gzip.no`，regexp 模块放在 `src/std/regexp.no`。两者均采用 ForwardFunc 机制，底层调用 Go 标准库实现。
- **Purpose**: 提供实用的数据压缩和文本模式匹配功能，完善标准库能力，满足实际应用需求。
- **Target Users**: 使用 Nolang 进行文件处理、数据传输、文本解析等场景的开发者。

## Goals
- 在 `src/std/archive/` 目录下添加 `gzip.no`，实现 gzip 压缩和解压缩功能
- 在 `src/std/` 目录下添加 `regexp.no`，实现正则表达式匹配和查找功能
- 使用 ForwardFunc 机制，底层调用 Go 的 `compress/gzip` 和 `regexp` 包
- 提供简洁的 Nolang 调用接口，与现有标准库风格保持一致
- 通过 `no vet src/std/` 和 `go test ./...` 验证

## Non-Goals (Out of Scope)
- 不实现纯 Nolang 的 deflate 算法（过于复杂）
- 不实现完整的 gzip 文件格式解析（仅委托给 Go）
- 不支持正则表达式的编译缓存（首次匹配即编译）
- 不支持复杂的正则表达式特性（如回溯控制、命名分组等）

## Background & Context
- 当前标准库已有 `tar.no` 和 `zip.no` 两个归档模块，均为纯 Nolang 实现
- `zip.no` 目前仅支持 stored（无压缩）条目，gzip 实现可复用 deflate 能力
- 标准库中复杂算法（如 SHA-256）已有纯 Nolang 实现，但 gzip 和 regexp 过于复杂，适合使用 ForwardFunc 机制
- ForwardFunc 机制允许 Nolang 函数调用 Go 实现的函数，已有 `vec.go`、`os.go`、`strconv.go` 等先例
- Go 标准库提供了成熟的 `compress/gzip` 和 `regexp` 包

## Functional Requirements

### Gzip 模块
- **FR-1**: `gzip-compress(data []byte, n i64)` → `(out []byte, out-n i64)` - 压缩数据
- **FR-2**: `gzip-decompress(data []byte, n i64)` → `(out []byte, out-n i64)` - 解压缩数据
- **FR-3**: 支持标准 gzip 格式（RFC 1952）
- **FR-4**: 处理常见的 gzip 文件，包括 tar.gz 文件

### Regexp 模块
- **FR-5**: `regexp-match(pattern str, text str)` → `(matched bool)` - 判断是否匹配
- **FR-6**: `regexp-find(pattern str, text str)` → `(match str, found bool)` - 查找第一个匹配
- **FR-7**: `regexp-find-all(pattern str, text str)` → `(matches []str, count i64)` - 查找所有匹配
- **FR-8**: `regexp-replace(pattern str, text str, repl str)` → `(result str)` - 替换匹配内容

## Non-Functional Requirements
- **NFR-1**: 性能：压缩/解压缩和正则匹配性能与 Go 标准库相当
- **NFR-2**: `no vet src/std/` 检查通过，无新错误
- **NFR-3**: 代码风格与现有标准库保持一致
- **NFR-4**: 提供清晰的用法示例和注释

## Constraints
- **Technical**: 必须使用 Nolang 的 ForwardFunc 机制，不引入新语言特性
- **Business**: 保持与现有标准库模块一致的调用风格
- **Dependencies**: 依赖 Go 标准库 `compress/gzip` 和 `regexp` 包

## Assumptions
- Nolang 的 ForwardFunc 机制支持返回多个值
- Nolang 的类型系统支持 `[]str`（字符串切片）
- Go 层可以正确处理 Nolang 的字符串和切片类型转换

## Acceptance Criteria

### AC-1: gzip-compress 功能
- **Given**: 一段原始字节数据
- **When**: 调用 `gzip-compress(data, n)`
- **Then**: 返回压缩后的数据，可被标准 gzip 工具解压
- **Verification**: `programmatic`

### AC-2: gzip-decompress 功能
- **Given**: 一段 gzip 压缩数据
- **When**: 调用 `gzip-decompress(data, n)`
- **Then**: 返回原始数据，与压缩前一致
- **Verification**: `programmatic`

### AC-3: regexp-match 功能
- **Given**: 正则表达式模式和文本
- **When**: 调用 `regexp-match(pattern, text)`
- **Then**: 返回是否匹配的布尔值，与 Go regexp.MatchString 结果一致
- **Verification**: `programmatic`

### AC-4: regexp-find 功能
- **Given**: 正则表达式模式和文本
- **When**: 调用 `regexp-find(pattern, text)`
- **Then**: 返回第一个匹配的字符串，未找到则 found=false
- **Verification**: `programmatic`

### AC-5: regexp-find-all 功能
- **Given**: 正则表达式模式和文本
- **When**: 调用 `regexp-find-all(pattern, text)`
- **Then**: 返回所有匹配的字符串切片和匹配数量
- **Verification**: `programmatic`

### AC-6: regexp-replace 功能
- **Given**: 正则表达式模式、文本和替换字符串
- **When**: 调用 `regexp-replace(pattern, text, repl)`
- **Then**: 返回替换后的字符串，与 Go regexp.ReplaceAllString 结果一致
- **Verification**: `programmatic`

### AC-7: 编译验证
- **Given**: 新增的 gzip.no 和 regexp.no 文件
- **When**: 执行 `make no` 和 `no vet src/std/`
- **Then**: 编译成功，无错误输出
- **Verification**: `programmatic`

### AC-8: Go 测试验证
- **Given**: 新增的 builtin/gzip.go 和 builtin/regexp.go 文件
- **When**: 执行 `go test ./...`
- **Then**: 所有测试通过
- **Verification**: `programmatic`

## Open Questions
- [ ] regexp-find-all 返回 `[]str` 是否需要特殊处理？需要确认 Nolang 对字符串切片的支持程度
- [ ] gzip 解压时输出缓冲区大小如何确定？可能需要先解压到内存再返回
