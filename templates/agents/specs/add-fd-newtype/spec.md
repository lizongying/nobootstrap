# fd Newtype 类型安全 Spec

## Why

标准库中所有文件描述符（file descriptor）字段与参数当前使用 `i64` 类型，导致 fd 可与任意整数（端口号、计数、PID 等）互换，无法在类型层面区分，容易误用。引入 `fd = i64` 类型别名并以 newtype 语义对待，使 `fd` 与 `i64` 在类型系统中互斥，从源头防止 fd 被乱用。

## What Changes

- 在 `src/std/fs.no` 定义单具体类型别名 `fd = i64`（fd 的底层表示为 i64）
- 将标准库中所有 `fd i64` 字段、`(fd i64)` 参数、`(fd i64)` 返回值改为 `fd fd` / `(fd fd)`
- 将标准 fd 常量改为显式类型标注形式：`STDIN-FD fd = 0`、`STDOUT-FD fd = 1`、`STDERR-FD fd = 2`（fs.no 与 io.no 两处）
- 将 `process.no` 中 `stdin-fd i64` / `stdout-fd i64` / `stderr-fd i64` 字段改为 `fd` 类型
- 将 `net/tls.no` 中 `listen-fd i64` 参数改为 `fd` 类型
- **BREAKING**: 编译器增强，使单具体类型别名具备 newtype 语义（`fd` ≠ `i64`），i64 变量不能赋值给 fd 变量或作为 fd 参数传递（反之亦然）

### 编译器增强（通用修复，非 fd 特化）

当前单具体类型别名（`name = known-type`）在编译器中是「损坏」的：
- 类型检查被静默跳过（`isConcreteType` 对别名返回 false，赋值兼容性检查被绕过）
- 代码生成回退到 `mapToLLVMType` 的 `default: return "i64"`（仅当底层恰为 i64 时偶然正确）

本次修复使单具体类型别名在编译器中正确工作：
1. **注册别名**: 在 generator.go 中注册单具体类型别名（name → underlying Type AST），类似现有的 `unionAliases` / `fnTypeAliases`
2. **代码生成解析**: `mapToLLVMType`、`resolveParamLLVMType`、`varLLVMType` 在 default 分支前查询别名表，解析到底层类型的 LLVM 表示
3. **类型检查 newtype 语义**: `isConcreteType` 识别已注册别名为具体类型（不再跳过检查）；`fd` 与 `i64` 视为不同类型，互赋值或互传参报类型错误
4. **整数字面量例外**: 整数字面量可赋值给整型基础类型的别名变量（如 `STDIN-FD fd = 0`），与现有 `n u8 = 200` 规则一致
5. **比较例外**: fd 可与整数字面量比较（如 `.fd < 0`、`.fd == -1`），用于有效性检查
6. **内建函数签名**: 更新 ForwardFunc/CLibCall 内建函数（open-read/open-write/open-file/read/write/close/net-listen/net-dial/net-accept/net-send/net-recv/net-udp-*/net-set-recv-timeout/unix-listen/unix-dial/net-icmp-open）的 fd 参数与返回值类型为 `fd`

## Impact

- **Affected specs**: 无既有 spec 直接相关
- **Affected code**:
  - 标准库: `src/std/fs.no`、`src/std/io.no`、`src/std/bufio.no`、`src/std/process.no`、`src/std/net/net.no`、`src/std/net/ws.no`、`src/std/net/server.no`、`src/std/net/sse.no`、`src/std/net/tls.no`、`src/std/net/unix.no`、`src/std/net/http.no`、`src/std/net/http2.no`、`src/std/net/quic.no`、`src/std/net/dns.no`、`src/std/net/proxy.no`
  - 编译器: `src/build/llvm/generator.go`（注册别名）、`src/build/llvm/types.go`（mapToLLVMType 别名解析）、`src/build/llvm/stmt.go`（resolveParamLLVMType / varLLVMType 别名解析）、`src/build/transpiler.go`（isConcreteType / 类型兼容性检查 / 别名注册）、内建函数注册位置（ForwardFunc/CLibCall 签名）
  - 文档: `.agents/skills/nolang-syntax/SKILL.md`（补充单具体类型别名 newtype 语义说明、fd 类型示例）

## ADDED Requirements

### Requirement: 单具体类型别名注册

编译器 SHALL 在程序遍历时注册所有单具体类型别名（`name = known-type` 形式，非 union、非 function-type），建立 name → underlying Type AST 的映射，供类型检查与代码生成查询。

#### Scenario: 注册 fd = i64
- **GIVEN** fs.no 中定义 `fd = i64`
- **WHEN** 编译器遍历程序语句
- **THEN** generator 的 `concreteTypeAliases` 映射中存在 `fd` → `i64` NamedType 条目

#### Scenario: 不影响 union 与 function-type 别名
- **GIVEN** 已有的 `int = i8 | i16 | ...` 与 `cb = (i64)(i64)` 别名
- **WHEN** 注册单具体类型别名
- **THEN** unionAliases 与 fnTypeAliases 机制不受影响，仍按原逻辑工作

### Requirement: 单具体类型别名代码生成解析

编译器 SHALL 在 LLVM 类型映射时解析单具体类型别名到底层类型的 LLVM 表示。

#### Scenario: fd 参数生成 i64
- **GIVEN** 函数参数声明为 `(fd fd, buf str, n i64)`
- **WHEN** 生成 LLVM IR
- **THEN** fd 参数的 LLVM 类型为 `i64`（底层类型解析结果）

#### Scenario: fd 结构体字段生成 i64
- **GIVEN** 结构体 `reader { fd fd }`
- **WHEN** 生成 LLVM IR
- **THEN** reader 结构体的 fd 字段 LLVM 类型为 `i64`

### Requirement: newtype 类型检查语义

编译器 SHALL 对单具体类型别名实施 newtype 语义：别名与其底层类型互为不同类型，变量赋值与函数参数传递需类型匹配。

#### Scenario: i64 变量不能赋值给 fd 变量
- **GIVEN** `x i64 = 5` 与 `f fd`
- **WHEN** 执行 `f = x`
- **THEN** 编译报类型错误（不能将 i64 赋值给 fd 变量）

#### Scenario: fd 变量不能作为 i64 参数传递
- **GIVEN** 函数 `f = (n i64) {}` 与 `fd-val fd`
- **WHEN** 执行 `f(fd-val)`
- **THEN** 编译报类型错误（不能将 fd 作为 i64 参数传递）

#### Scenario: 整数字面量可赋值给 fd
- **GIVEN** 声明 `STDIN-FD fd = 0`
- **WHEN** 编译
- **THEN** 编译通过（整数字面量可赋值给整型基础类型的别名变量）

#### Scenario: fd 可与整数字面量比较
- **GIVEN** `f fd` 与表达式 `f < 0`
- **WHEN** 编译
- **THEN** 编译通过（fd 与整数字面量的比较用于有效性检查）

#### Scenario: fd 可赋值给 fd
- **GIVEN** `a fd` 与 `b fd`
- **WHEN** 执行 `b = a`
- **THEN** 编译通过（同类型赋值）

### Requirement: 内建函数 fd 签名

内建函数（ForwardFunc/CLibCall）中所有文件描述符参数与返回值 SHALL 声明为 `fd` 类型，与标准库用法一致。

#### Scenario: read 内建函数接受 fd
- **GIVEN** 内建函数 `read` 签名为 `(fd fd, buf str, n i64) (n i64)`
- **WHEN** 调用 `read(.fd, buf, n)` 且 `.fd` 类型为 fd
- **THEN** 类型检查通过

#### Scenario: open-read 内建函数返回 fd
- **GIVEN** 内建函数 `open-read` 签名为 `(path str) (fd fd)`
- **WHEN** 执行 `f fd = fs.open-read(path)`
- **THEN** 类型检查通过，返回值类型为 fd

## MODIFIED Requirements

### Requirement: 标准库 fd 类型使用

标准库中所有文件描述符相关的结构体字段、函数参数、函数返回值 SHALL 使用 `fd` 类型，不再使用 `i64`。

#### Scenario: reader/writer 结构体
- **GIVEN** `src/std/io.no`
- **WHEN** 定义 reader 与 writer 结构体
- **THEN** 字段声明为 `fd fd`（不再是 `fd i64`）

#### Scenario: file 结构体
- **GIVEN** `src/std/fs.no`
- **WHEN** 定义 file 结构体
- **THEN** 字段声明为 `fd fd`

#### Scenario: 网络 listener/conn 结构体
- **GIVEN** `src/std/net/net.no`、`src/std/net/ws.no`、`src/std/net/server.no`、`src/std/net/sse.no`、`src/std/net/tls.no`、`src/std/net/unix.no`、`src/std/net/http.no`、`src/std/net/http2.no`、`src/std/net/quic.no`
- **WHEN** 定义含 fd 字段的结构体
- **THEN** 所有 fd 相关字段类型为 `fd`

#### Scenario: fd 相关函数参数与返回值
- **GIVEN** io.no（reader.from-fd、writer.from-fd）、bufio.no（reader.init）、net/tls.no（tls-recv-n、tls-read-record、tls-send-raw、tls-server-init、tls-server-accept）、net/server.no（fd-of）、net/unix.no（fd-of）、net/net.no（fd-of）、net/dns.no（dns-dial）、net/proxy.no（proxy-connect、proxy-dial、proxy-dial-auth、proxy-config.connect、socks5-connect、socks5-dial）
- **WHEN** 声明这些函数
- **THEN** fd 参数类型为 `fd`，fd 返回值类型为 `fd`

#### Scenario: 标准 fd 常量
- **GIVEN** fs.no 与 io.no 中的 STDIN-FD / STDOUT-FD / STDERR-FD
- **WHEN** 定义常量
- **THEN** 使用显式类型标注 `STDIN-FD fd = 0`、`STDOUT-FD fd = 1`、`STDERR-FD fd = 2`

#### Scenario: process.no 进程管道 fd 字段
- **GIVEN** `src/std/process.no` 中 process 结构体的 stdin-fd / stdout-fd / stderr-fd
- **WHEN** 定义字段
- **THEN** 类型为 `fd`（不再是 `i64`）
