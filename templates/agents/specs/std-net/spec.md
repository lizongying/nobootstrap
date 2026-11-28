# 标准库 - net 网络模块 - Product Requirement Document

## Overview
- **Summary**: 为 Nolang 标准库添加 `net` 模块，提供 TCP 网络编程能力。模块放在 `src/std/net/net.no`，底层使用 POSIX socket API（socket/bind/listen/accept/connect/send/recv）实现，采用 ForwardFunc + CLibCall 混合机制。
- **Purpose**: 提供基本的 TCP 服务端和客户端网络通信功能，完善标准库能力，满足网络编程需求。
- **Target Users**: 使用 Nolang 进行网络编程、服务端开发、IPC 通信等场景的开发者。

## Goals
- 在 `src/std/net/` 目录下添加 `net.no`，实现 TCP listener 和 conn 封装
- 在 `src/builtin/` 添加 `net.go`，注册网络内建函数
- 在 `src/build/llvm/decl.go` 添加 socket C 函数声明
- 在 `src/build/llvm/call_stdlib.go` 添加 ForwardFunc LLVM 代码生成
- 使用 ForwardFunc 机制实现 `net-listen`、`net-dial`、`net-accept`（多步 socket 操作）
- 使用 CLibCall 机制实现 `net-send`、`net-recv`（简单 1:1 C 函数映射）
- 复用 `close()` 内建函数关闭 socket fd
- 通过 `make no` 和 `no vet src/std/` 验证

## Non-Goals (Out of Scope)
- 不实现 UDP 支持（后续可扩展）
- 不实现 DNS 解析（`getaddrinfo`），仅支持 IP 地址
- 不实现非阻塞 I/O / epoll / select
- 不实现 TLS/SSL 加密通信
- 不实现 IPv6 支持（仅 AF_INET / IPv4）
- 不实现完整的 `sockaddr` 抽象层

## Background & Context
- 当前标准库已有 `process` 模块（POSIX fork/exec/pipe/waitpid）和 `fs` 模块（read/write/close）
- `net` 模块复用 `fs` 模块的 `read`/`write`/`close` 内建函数进行 I/O 操作
- ForwardFunc 机制允许自定义 LLVM IR 生成，适合 `net-listen`（socket+setsockopt+bind+listen）等复合操作
- CLibCall 机制适合 `send`/`recv` 等直接映射到 C 函数的操作
- macOS `sockaddr_in` 结构体布局（16 字节）：sin_len(1) + sin_family(1) + sin_port(2) + sin_addr(4) + sin_zero(8)

## Functional Requirements

### 内建函数（底层实现）
- **FR-1**: `net-listen(host str, port i64)` → `(fd i64)` — 创建 TCP 监听 socket（socket + setsockopt + bind + listen），返回 fd（-1=失败）
- **FR-2**: `net-dial(host str, port i64)` → `(fd i64)` — 创建 TCP 客户端连接（socket + connect），返回 fd（-1=失败）
- **FR-3**: `net-accept(listen-fd i64)` → `(fd i64)` — 接受 TCP 连接，返回客户端 fd（-1=失败）
- **FR-4**: `net-send(fd i64, data str, n i64)` → `(written i64)` — 发送数据，返回实际发送字节数（-1=失败）
- **FR-5**: `net-recv(fd i64, buf str, n i64)` → `(read-n i64)` — 接收数据，返回实际接收字节数（-1=失败或 0=连接关闭）

### 标准库封装（Nolang 层）
- **FR-6**: `listener` 结构体 — 封装监听 socket fd
  - `listener.listen(host, port)` → `(ok bool)` — 开始监听
  - `listener.accept()` → `(conn conn, ok bool)` — 接受连接，返回 conn 结构体
  - `listener.close()` — 关闭监听 socket
  - `listener.fd-of()` → `(fd i64)` — 获取 fd

- **FR-7**: `conn` 结构体 — 封装连接 socket fd
  - `conn.dial(host, port)` → `(ok bool)` — 建立连接
  - `conn.send(data str)` → `(written i64)` — 发送字符串
  - `conn.recv(buf str, n i64)` → `(read-n i64)` — 接收数据
  - `conn.recv-line()` → `(line str, ok bool)` — 接收一行（最多 4096 字节）
  - `conn.close()` — 关闭连接
  - `conn.fd-of()` → `(fd i64)` — 获取 fd

- **FR-8**: 便捷函数
  - `net-listen-on(host str, port i64)` → `(l listener, ok bool)` — 创建并返回 listener
  - `net-dial-to(host str, port i64)` → `(c conn, ok bool)` — 创建并返回 conn

### 常量
- **FR-9**: 定义 `AF-INET=2`、`SOCK-STREAM=1`、`SOL-SOCKET=0xFFFF`、`SO-REUSEADDR=0x4`、`BACKLOG=128` 等网络常量

## Non-Functional Requirements
- **NFR-1**: `make no` 编译成功，无错误
- **NFR-2**: `no vet src/std/` 检查通过，无新错误
- **NFR-3**: 代码风格与现有标准库（process.no、fs.no）保持一致
- **NFR-4**: 提供清晰的用法示例和注释
- **NFR-5**: 正确处理 macOS 平台的 `sockaddr_in` 结构体布局

## Constraints
- **Technical**: 必须使用 Nolang 的 ForwardFunc / CLibCall 机制，不引入新语言特性
- **Business**: 保持与现有标准库模块（process.no、fs.no）一致的调用风格
- **Dependencies**: 依赖 POSIX socket API（socket、bind、listen、accept、connect、send、recv、inet_pton、htons、setsockopt）

## Assumptions
- Nolang 的 ForwardFunc 机制支持自定义 LLVM IR 生成（已在 process 模块验证）
- Nolang 的 CLibCall 机制支持 i32→i64 类型转换（已在 process 模块验证）
- macOS 平台的 `sockaddr_in` 结构体为 16 字节，sin_family 偏移为 1（sin_len 在偏移 0）
- `close()` 内建函数（来自 fs 模块）可直接用于关闭 socket fd

## Acceptance Criteria

### AC-1: net-listen 功能
- **Given**: 一个 IP 地址和端口号
- **When**: 调用 `net-listen('127.0.0.1', 8080)`
- **Then**: 返回有效的 socket fd（>0），端口处于 LISTEN 状态
- **Verification**: `programmatic`

### AC-2: net-dial 功能
- **Given**: 一个运行中的 TCP 服务端地址
- **When**: 调用 `net-dial('127.0.0.1', 8080)`
- **Then**: 返回有效的 socket fd（>0），连接建立成功
- **Verification**: `programmatic`

### AC-3: net-accept 功能
- **Given**: 一个处于 LISTEN 状态的 socket fd
- **When**: 有客户端连接时调用 `net-accept(listen-fd)`
- **Then**: 返回客户端 socket fd（>0）
- **Verification**: `programmatic`

### AC-4: net-send / net-recv 功能
- **Given**: 一个已连接的 socket fd
- **When**: 调用 `net-send(fd, data, n)` 和 `net-recv(fd, buf, n)`
- **Then**: 数据正确发送和接收，返回值与实际字节数一致
- **Verification**: `programmatic`

### AC-5: listener / conn 结构体封装
- **Given**: Nolang 层的 listener 和 conn 结构体
- **When**: 使用 `listener.listen()`、`listener.accept()`、`conn.send()`、`conn.recv()` 等方法
- **Then**: 方法正确调用底层内建函数并返回预期结果
- **Verification**: `programmatic`

### AC-6: 编译验证
- **Given**: 新增的 net.go、net.no 文件和修改的 decl.go、call_stdlib.go
- **When**: 执行 `make no` 和 `no vet src/std/`
- **Then**: 编译成功，无错误输出
- **Verification**: `programmatic`

## Open Questions
- [x] macOS `sockaddr_in` 布局确认：sin_len(1) + sin_family(1) + sin_port(2) + sin_addr(4) + sin_zero(8) = 16 字节
- [x] `htons` 可在 LLVM IR 中用位运算实现（(port & 0xFF) << 8 | (port >> 8) & 0xFF），无需调用 C 函数
- [x] `close()` 来自 fs 模块，可直接复用关闭 socket fd
