# Tasks

- [ ] Task 1: 清理 TLS/HTTPS 调试日志，引入 `NOLANG_TLS_DEBUG` 环境变量控制
  - [ ] SubTask 1.1: 在 `src/std/net/tls.no` 顶部添加 `tls-debug-enabled` 全局变量与 `tls-debug` 辅助函数（参照 `NOLANG_LSP_DEBUG` 模式，使用 `os.get-env('NOLANG_TLS_DEBUG')` 初始化）
  - [ ] SubTask 1.2: 替换 `src/std/net/tls.no` 中所有 `io.errln(...)` 调试日志为 `tls-debug(...)` 调用（仅当 `tls-debug-enabled` 为真时输出）
  - [ ] SubTask 1.3: 替换 `src/std/net/server.no` 中 `https-server-conn` 相关的 `io.errln(...)` 调用为 `tls-debug(...)` 调用
  - [ ] SubTask 1.4: 验证 `no vet src/std/net/` 通过

- [ ] Task 2: 为 `https-server-conn` 补齐与 `http-server-conn` 对等的方法
  - [ ] SubTask 2.1: 实现 `https-server-conn.write-error`（参照 `http-server-conn.write-error`，通过 `.tls.send` 发送）
  - [ ] SubTask 2.2: 实现 `https-server-conn.write-redirect`
  - [ ] SubTask 2.3: 实现 `https-server-conn.get-cookie`（解析 Cookie 标头）
  - [ ] SubTask 2.4: 实现 `https-server-conn.get-signed-cookie`（HMAC-SHA256 验证）
  - [ ] SubTask 2.5: 实现 `https-server-conn.verify-basic-auth`（Base64 解码 + 常数时间比较）
  - [ ] SubTask 2.6: 实现 `https-server-conn.set-signed-cookie`
  - [ ] SubTask 2.7: 验证 `no vet src/std/net/server.no` 通过

- [ ] Task 3: 新增 HTTPS 客户端显式便捷函数
  - [ ] SubTask 3.1: 在 `src/std/net/http.no` 添加 `https-do`（强制 use-tls=true，URL 必须以 `https://` 开头，否则返回 nil）
  - [ ] SubTask 3.2: 添加 `https-do-req`（与 `http-do-req` 对应，强制 TLS）
  - [ ] SubTask 3.3: 添加 `https-get`、`https-post`、`https-put`、`https-delete`、`https-patch` 便捷函数
  - [ ] SubTask 3.4: 添加 `https-set-basic-auth`、`https-set-bearer-auth`、`https-get-auth`、`https-post-auth`（或显式说明复用 `http-*` 版本，因为 http-request 结构体通用）
  - [ ] SubTask 3.5: 验证 `no vet src/std/net/http.no` 通过

- [ ] Task 4: 新增自定义证书加载 API
  - [ ] SubTask 4.1: 在 `src/std/crypto/x509.no` 添加 `x509-load-cert-der-from-file`（使用 `fs` 读取整个文件返回 `?[]byte`）
  - [ ] SubTask 4.2: 在 `src/std/crypto/x509.no` 添加 `x509-pem-to-der`（识别 PEM 标记并 Base64 解码，返回 `?[]byte`）
  - [ ] SubTask 4.3: 在 `src/std/crypto/x509.no` 添加 `x509-load-cert-pem-from-file`（读取 PEM 文件并转 DER）
  - [ ] SubTask 4.4: 在 `src/std/crypto/x509.no` 添加 `x509-load-key-pem-from-file`（读取 PEM 私钥并转 DER）
  - [ ] SubTask 4.5: 在 `src/std/net/tls.no` 添加 `tls-load-cert-from-file`（自动判断 DER/PEM：检查文件首字节是否为 `0x30`（DER SEQUENCE）或首行是否为 `-----BEGIN`）
  - [ ] SubTask 4.6: 在 `src/std/net/tls.no` 添加 `tls-load-key-from-file`（同上，针对私钥）
  - [ ] SubTask 4.7: 在 `src/std/net/tls.no` 添加 `tls-server-init-with-cert(fd i64, cert []byte, n []byte, d []byte, e i64) (conn ?tls-server-conn)`（不生成自签名证书，直接使用传入参数）
  - [ ] SubTask 4.8: 验证 `no vet src/std/crypto/x509.no` 与 `no vet src/std/net/tls.no` 通过

- [ ] Task 5: 更新文档
  - [ ] SubTask 5.1: 更新 `docs/docs/std/overview.md` 的 `net/tls` 章节，补充 `NOLANG_TLS_DEBUG`、`tls-load-cert-from-file`、`tls-load-key-from-file`、`tls-server-init-with-cert` 说明
  - [ ] SubTask 5.2: 更新 `net/server` 章节，补充 HTTPS 服务器完整方法列表（含 `write-error`、`write-redirect`、认证辅助方法）
  - [ ] SubTask 5.3: 更新 `net/http` 章节，补充 HTTPS 显式便捷函数（`https-get` 等）
  - [ ] SubTask 5.4: 更新 `crypto/x509` 章节，补充 PEM 解析函数说明

- [ ] Task 6: 扩展测试
  - [ ] SubTask 6.1: 在 `tests/https-server.no` 添加 HTTPS 服务器对等方法测试（`write-error`、`write-redirect`、`verify-basic-auth`、`get-cookie`）
  - [ ] SubTask 6.2: 添加 HTTPS 客户端显式 API 测试（`https-get`、`https-post`）
  - [ ] SubTask 6.3: 添加自定义证书加载测试（生成临时 DER/PEM 文件并加载验证）
  - [ ] SubTask 6.4: 添加 `NOLANG_TLS_DEBUG` 环境变量控制测试（默认无输出、启用后有输出）
  - [ ] SubTask 6.5: 端到端测试：自定义证书 HTTPS 服务器 + HTTPS 客户端往返

- [ ] Task 7: 完整编译与验证
  - [ ] SubTask 7.1: `make no` 编译成功
  - [ ] SubTask 7.2: `no vet src/std/` 无错误
  - [ ] SubTask 7.3: 运行 `no test tests/https-server.no` 通过
  - [ ] SubTask 7.4: `make package` 构建交付物

# Task Dependencies
- Task 2 depends on Task 1（调试日志清理后再补齐方法，避免新方法引入新日志）
- Task 3 depends on Task 1
- Task 4 depends on Task 1
- Task 5 depends on Task 2, Task 3, Task 4
- Task 6 depends on Task 2, Task 3, Task 4
- Task 7 depends on Task 5, Task 6
