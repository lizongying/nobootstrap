# 标准库 - net 网络模块 - The Implementation Plan (Decomposed and Prioritized Task List)

## [ ] Task 1: 创建 src/builtin/net.go — 注册网络内建函数

- **Priority**: high
- **Depends On**: None
- **Description**:
  - 创建 `src/builtin/net.go` 文件
  - 注册以下 ForwardFunc 内建函数：
    - `net-listen(host str, port i64)` → `(fd i64)` — TCP 监听
    - `net-dial(host str, port i64)` → `(fd i64)` — TCP 客户端连接
    - `net-accept(listen-fd i64)` → `(fd i64)` — 接受连接
  - 注册以下 CLibCall 内建函数：
    - `net-send(fd i64, data str, n i64)` → `(written i64)` — 发送数据（映射到 `send`）
    - `net-recv(fd i64, buf str, n i64)` → `(read-n i64)` — 接收数据（映射到 `recv`）
  - 参考 `src/builtin/process.go` 和 `src/builtin/database.go` 的注册模式
- **Acceptance Criteria Addressed**: AC-1, AC-2, AC-3, AC-4, AC-6
- **Test Requirements**:
  - `programmatic` TR-1.1: `go build ./src/builtin/...` 编译通过
- **Notes**: ForwardFunc 需要在 call_stdlib.go 中实现对应的 LLVM IR 生成

## [ ] Task 2: 在 decl.go 添加 socket C 函数声明

- **Priority**: high
- **Depends On**: Task 1
- **Description**:
  - 在 `src/build/llvm/decl.go` 的 `writeDeclarations` 函数末尾添加以下声明：
    - `declare i32 @socket(i32, i32, i32)`
    - `declare i32 @setsockopt(i32, i32, i32, i8*, i32)`
    - `declare i32 @bind(i32, i8*, i32)`
    - `declare i32 @listen(i32, i32)`
    - `declare i32 @accept(i32, i8*, i32*)`
    - `declare i32 @connect(i32, i8*, i32)`
    - `declare i64 @send(i32, i8*, i64, i32)`
    - `declare i64 @recv(i32, i8*, i64, i32)`
    - `declare i32 @inet_pton(i32, i8*, i8*)`
  - 添加注释说明区块标题
- **Acceptance Criteria Addressed**: AC-6
- **Test Requirements**:
  - `programmatic` TR-2.1: 编译通过，LLVM IR 输出包含这些声明
- **Notes**: 参考 process 模块（fork/pipe/waitpid）的声明方式

## [ ] Task 3: 在 call_stdlib.go 添加 net-* ForwardFunc LLVM 代码生成

- **Priority**: high
- **Depends On**: Task 2
- **Description**:
  - 在 `src/build/llvm/call_stdlib.go` 的 `callBuiltin` 函数中添加以下 ForwardFunc 处理：

  - **net-listen(host str, port i64) → (fd i64)**:
    1. 从 str 参数提取 i8* 数据指针（`makeNullTerminatedStr`）
    2. 分配 16 字节 `sockaddr_in` 缓冲区，清零
    3. 设置 sin_family = AF_INET(2)（偏移 1，i8）
    4. 计算 htons(port)：`(port & 0xFF) << 8 | (port >> 8) & 0xFF`，存入偏移 2（i16）
    5. 调用 `inet_pton(AF_INET, host, &sin_addr)`（偏移 4）
    6. 调用 `socket(AF_INET, SOCK_STREAM, 0)` 获取 fd
    7. 调用 `setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &val, 4)`
    8. 调用 `bind(fd, &sockaddr, 16)`
    9. 调用 `listen(fd, 128)`
    10. 检查所有步骤返回值，失败返回 -1，成功返回 fd

  - **net-dial(host str, port i64) → (fd i64)**:
    1. 同 net-listen 步骤 1-5 构造 `sockaddr_in`
    2. 调用 `socket(AF_INET, SOCK_STREAM, 0)` 获取 fd
    3. 调用 `connect(fd, &sockaddr, 16)`
    4. 失败返回 -1，成功返回 fd

  - **net-accept(listen-fd i64) → (fd i64)**:
    1. 分配 16 字节 `sockaddr` 缓冲区
    2. 分配 i32 用于 addrlen
    3. 调用 `accept(listen-fd, &addr, &addrlen)`
    4. sext i32 → i64 返回

  - 参考 `process-fork`、`process-pipe`、`process-waitpid` 的 LLVM IR 生成模式
- **Acceptance Criteria Addressed**: AC-1, AC-2, AC-3, AC-6
- **Test Requirements**:
  - `programmatic` TR-3.1: `make no` 编译成功
  - `programmatic` TR-3.2: 生成的 LLVM IR 包含正确的 socket 调用序列
- **Notes**: 需要 `g.tmpIdx++` 确保寄存器名唯一；使用 `g.indent()` 保持缩进

## [ ] Task 4: 创建 src/std/net/net.no — Nolang 标准库封装

- **Priority**: high
- **Depends On**: Task 3
- **Description**:
  - 创建 `src/std/net/net.no` 文件
  - 添加文件头部注释和用法示例
  - 声明内建函数（build-in 注释风格，参考 process.no）
  - 定义网络常量：AF-INET、SOCK-STREAM、SOL-SOCKET、SO-REUSEADDR、BACKLOG
  - 定义 `listener` 结构体和方法：
    - `listener.listen(host, port)` → `(ok bool)`
    - `listener.accept()` → `(c conn, ok bool)`
    - `listener.close()`
    - `listener.fd-of()` → `(fd i64)`
  - 定义 `conn` 结构体和方法：
    - `conn.dial(host, port)` → `(ok bool)`
    - `conn.send(data str)` → `(written i64)`
    - `conn.recv(buf str, n i64)` → `(read-n i64)`
    - `conn.recv-line()` → `(line str, ok bool)`
    - `conn.close()`
    - `conn.fd-of()` → `(fd i64)`
  - 定义便捷函数：`net-listen-on`、`net-dial-to`
- **Acceptance Criteria Addressed**: AC-5, AC-6
- **Test Requirements**:
  - `programmatic` TR-4.1: `./bin/no vet src/std/net/net.no` 无错误
  - `human-judgement` TR-4.2: 注释清晰，用法示例正确
- **Notes**: 参考 process.no 和 fs.no 的注释风格；复用 `close()` 内建函数

## [ ] Task 5: 更新 docs/docs/std/overview.md 文档

- **Priority**: medium
- **Depends On**: Task 4
- **Description**:
  - 在 `docs/docs/std/overview.md` 中添加 `net` 模块章节
  - 位置：在 `process` 模块章节之后
  - 包含：模块概述、常量列表、结构体定义、方法列表、用法示例
- **Acceptance Criteria Addressed**: AC-5
- **Test Requirements**:
  - `human-judgement` TR-5.1: 文档清晰准确，与实际实现一致
- **Notes**: 参考 process 模块的文档格式

## [ ] Task 6: 完整编译验证

- **Priority**: high
- **Depends On**: Task 3, Task 4
- **Description**:
  - 运行 `make no` 重新编译 no 二进制
  - 运行 `./bin/no vet src/std/` 确保整个标准库无错误
  - 检查 LLVM IR 输出是否包含正确的 socket 函数声明和调用
- **Acceptance Criteria Addressed**: AC-6
- **Test Requirements**:
  - `programmatic` TR-6.1: `make no` 编译成功
  - `programmatic` TR-6.2: `no vet src/std/` 无错误
- **Notes**: 最终验证步骤
