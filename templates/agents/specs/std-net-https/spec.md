# std/net HTTPS 可用 Server & Client Spec

## Why
Nolang 标准库 `src/std/net` 已有 HTTPS 客户端（`http.no` 通过 `https://` URL 自动启用 TLS）和 HTTPS 服务器（`server.no` 的 `https-server`/`https-server-conn`）的基础实现，但存在大量 `io.errln` 调试日志污染 stderr、服务器端方法不完整（缺少 `write-error`/`write-redirect`/认证辅助方法）、仅支持内嵌自签名证书、缺少显式 HTTPS 客户端便捷函数等问题，导致 HTTPS 在生产环境中尚不可用。

## What Changes
- 移除 `tls.no`、`server.no` 中所有 `io.errln(...)` 调试日志，改为通过 `NOLANG_TLS_DEBUG` 环境变量控制（与现有 `NOLANG_LSP_DEBUG` 模式一致）
- 为 `https-server-conn` 补齐与 `http-server-conn` 对等的方法：`write-error`、`write-redirect`、`get-cookie`、`get-signed-cookie`、`verify-basic-auth`、`set-signed-cookie`
- 新增 HTTPS 客户端显式便捷函数：`https-get`、`https-post`、`https-put`、`https-delete`、`https-patch`、`https-do`、`https-do-req`
- 新增从文件加载证书与私钥的能力：`tls-load-cert-from-file`、`tls-load-key-from-file`（DER 与 PEM 格式）
- 新增 `tls-server-init-with-cert`：允许使用自定义证书与密钥初始化 TLS 服务器连接
- 更新 `docs/docs/std/overview.md` 文档，补齐 HTTPS 服务器与客户端完整 API 说明
- 扩展 `tests/https-server.no` 覆盖新功能

## Impact
- Affected specs: `std-net`（基础 TCP 已完成，本变更在其之上补齐 HTTPS 可用性）
- Affected code:
  - `src/std/net/tls.no` — 清理调试日志，新增证书加载 API 与 `tls-server-init-with-cert`
  - `src/std/net/server.no` — 清理调试日志，补齐 `https-server-conn` 对等方法
  - `src/std/net/http.no` — 新增 HTTPS 显式便捷函数
  - `src/std/crypto/x509.no` — 新增 PEM 解析辅助函数（`x509-load-cert-der-from-file`、`x509-load-cert-pem-from-file`、`x509-load-key-pem-from-file`）
  - `docs/docs/std/overview.md` — 文档更新
  - `tests/https-server.no` — 扩展测试

## ADDED Requirements

### Requirement: HTTPS 调试日志可控
系统 SHALL 通过环境变量 `NOLANG_TLS_DEBUG` 控制 TLS/HTTPS 调试日志输出。未设置时不输出任何调试日志；设置为非空字符串时输出详细调试信息。遵循现有 `NOLANG_LSP_DEBUG` 模式。

#### Scenario: 默认无调试日志
- **WHEN** 未设置 `NOLANG_TLS_DEBUG` 环境变量
- **THEN** TLS 握手与 HTTPS 通信过程不向 stderr 输出任何调试信息

#### Scenario: 启用调试日志
- **WHEN** 设置 `NOLANG_TLS_DEBUG=1`
- **THEN** TLS 握手与 HTTPS 通信过程向 stderr 输出详细调试信息

### Requirement: HTTPS 服务器方法对等
`https-server-conn` SHALL 提供与 `http-server-conn` 对等的方法集，包括 `write-error`、`write-redirect`、`get-cookie`、`get-signed-cookie`、`verify-basic-auth`、`set-signed-cookie`。所有方法通过底层 `tls-server-conn.send` 发送加密数据。

#### Scenario: 写入错误响应
- **WHEN** 调用 `conn.write-error(404, 'Not Found')`
- **THEN** 通过 TLS 连接发送 404 状态行、Content-Type、Content-Length、Connection: close 标头与错误消息体

#### Scenario: 写入重定向响应
- **WHEN** 调用 `conn.write-redirect(302, 'https://example.com/new')`
- **THEN** 通过 TLS 连接发送 302 状态行、Location 标头、Content-Length: 0 与 Connection: close

#### Scenario: 验证 Basic 认证
- **WHEN** 调用 `conn.verify-basic-auth('user', 'pass')`
- **THEN** 从 Authorization 标头提取并 Base64 解码凭据，与期望值常数时间比较，返回验证结果

#### Scenario: 取得 Cookie
- **WHEN** 调用 `conn.get-cookie('session')`
- **THEN** 从 Cookie 标头解析指定名称的值，返回 `?str`（nil=未找到）

### Requirement: HTTPS 客户端显式 API
系统 SHALL 提供显式 HTTPS 客户端便捷函数：`https-do`、`https-do-req`、`https-get`、`https-post`、`https-put`、`https-delete`、`https-patch`，语义与对应 `http-*` 函数一致，但强制使用 TLS（URL 必须以 `https://` 开头）。

#### Scenario: HTTPS GET 请求
- **WHEN** 调用 `https-get('https://example.com/api')`
- **THEN** 通过 TLS 连接发送 GET 请求并返回 `?http-response`

#### Scenario: HTTPS POST 请求
- **WHEN** 调用 `https-post('https://example.com/api', '{"key":"value"}')`
- **THEN** 通过 TLS 连接发送含请求体的 POST 请求并返回 `?http-response`

#### Scenario: 非 HTTPS URL 拒绝
- **WHEN** 调用 `https-get('http://example.com/api')`
- **THEN** 返回 nil（URL 必须以 `https://` 开头）

### Requirement: 自定义证书加载
系统 SHALL 提供从文件加载 X.509 证书与 RSA 私钥的能力，支持 DER 与 PEM 格式。

#### Scenario: 从 DER 文件加载证书
- **WHEN** 调用 `tls-load-cert-from-file('/path/to/cert.der')`
- **THEN** 返回 `?[]byte`，包含证书 DER 数据（nil=文件不存在或读取失败）

#### Scenario: 从 PEM 文件加载证书
- **WHEN** 调用 `tls-load-cert-from-file('/path/to/cert.pem')`
- **THEN** 自动识别 PEM 标记（`-----BEGIN CERTIFICATE-----`），Base64 解码内容，返回 `?[]byte` DER 数据

#### Scenario: 从 PEM 文件加载 RSA 私钥
- **WHEN** 调用 `tls-load-key-from-file('/path/to/key.pem')`
- **THEN** 自动识别 PEM 标记（`-----BEGIN RSA PRIVATE KEY-----` 或 `-----BEGIN PRIVATE KEY-----`），Base64 解码，返回 `?[]byte` DER 数据

#### Scenario: 使用自定义证书初始化 TLS 服务器
- **WHEN** 调用 `tls-server-init-with-cert(fd, cert-bytes, n-bytes, d-bytes, e-val)`
- **THEN** 返回 `?tls-server-conn`，使用提供的证书与密钥而非内嵌密钥

## MODIFIED Requirements

### Requirement: TLS 服务器初始化
`tls-server-init` 仍用于内嵌密钥场景（自签名证书）。新增 `tls-server-init-with-cert` 用于自定义证书场景。两者均不输出调试日志（除非启用 `NOLANG_TLS_DEBUG`）。`tls-server-accept` 内部调用 `tls-server-init`，行为不变。

## REMOVED Requirements

### Requirement: 硬编码调试日志
**Reason**: 生产环境中 `io.errln` 调试日志污染 stderr，影响可用性
**Migration**: 改为通过 `NOLANG_TLS_DEBUG` 环境变量控制；默认不输出
