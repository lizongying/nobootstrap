# Tasks

- [x] Task 1: 编译器注册单具体类型别名
  - [x] SubTask 1.1: 在 `src/build/llvm/generator.go` 添加 `concreteTypeAliases map[string]parser.Type` 字段（参照现有 `unionAliases`/`fnTypeAliases` 声明）
  - [x] SubTask 1.2: 在 generator 遍历 program.Statements 注册别名处（约 716-733 行），对 `ta.Type != nil` 且非 `*parser.FunctionType` 的情况，将 `ta.Name → ta.Type` 存入 `concreteTypeAliases`
  - [x] SubTask 1.3: 编写最小 .no 测试文件验证 `fd = i64` 别名被注册（调试后保留测试）

- [x] Task 2: 编译器代码生成解析别名
  - [x] SubTask 2.1: 在 `src/build/llvm/types.go` 的 `mapToLLVMType` 中，于 default 分支前查询 `g.concreteTypeAliases`，命中则递归解析底层类型的 LLVM 表示
  - [x] SubTask 2.2: 在 `src/build/llvm/stmt.go` 的 `resolveParamLLVMType` 中，对 `*parser.NamedType` 先查询 `concreteTypeAliases`，命中则用底层 Type AST 继续解析
  - [x] SubTask 2.3: 在 `src/build/llvm/stmt.go` 的 `varLLVMType` 中，同样对 NamedType 查询别名表解析
  - [x] SubTask 2.4: 验证 `fd = i64` 的参数/变量/字段在 LLVM IR 中正确生成为 `i64`

- [x] Task 3: 编译器类型检查 newtype 语义
  - [x] SubTask 3.1: 在 `src/build/transpiler.go` 中建立类型别名注册（可在 ValidateTypes 阶段先收集所有 TypeAlias 单具体别名到 map）
  - [x] SubTask 3.2: 修改 `isConcreteType`（约 173-185 行），对已注册的单具体别名名返回 true（不再跳过检查）
  - [x] SubTask 3.3: 在赋值兼容性检查（约 6464-6472 行）与 `isArgTypeCompatible`（约 8304-8372 行）中，实施 newtype 语义：别名名 ≠ 底层类型名，互赋值/互传参报错
  - [x] SubTask 3.4: 添加例外：整数字面量可赋值给整型基础类型的别名（检测 RHS 为 IntegerLiteral 且别名底层为整型）；fd 可与整数字面量比较（`<` `>` `==` `!=` 等）
  - [x] SubTask 3.5: 在 `src/parser/parser_test.go` 或对应测试文件添加 newtype 语义测试（i64↔fd 互赋报错、字面量赋值通过、fd↔fd 通过、字面量比较通过）

- [x] Task 4: 更新内建函数 fd 签名
  - [x] SubTask 4.1: 定位 ForwardFunc/CLibCall 内建函数注册位置（Go 编译器代码中注册 open-read/open-write/open-file/read/write/close/net-listen/net-dial/net-accept/net-send/net-recv/net-udp-open/net-udp-sendto/net-udp-recvfrom/net-set-recv-timeout/unix-listen/unix-dial/net-icmp-open 的位置）
  - [x] SubTask 4.2: 将上述内建函数签名中 fd 参数与返回值类型从 `i64` 改为 `fd`
  - [x] SubTask 4.3: 同步更新 fs.no / net.no / unix.no 中这些内建函数的文档注释签名

- [x] Task 5: 标准库定义 fd 类型并更新常量
  - [x] SubTask 5.1: 在 `src/std/fs.no` 定义 `fd = i64`（放在 file 结构体定义前、标准 fd 常量附近）
  - [x] SubTask 5.2: 在 fs.no 将 `STDIN-FD = 0` / `STDOUT-FD = 1` / `STDERR-FD = 2` 改为 `STDIN-FD fd = 0` / `STDOUT-FD fd = 1` / `STDERR-FD fd = 2`
  - [x] SubTask 5.3: 在 io.no 将 `STDIN-FD = 0` / `STDOUT-FD = 1` / `STDERR-FD = 2` 改为显式 fd 类型标注形式

- [x] Task 6: 标准库替换结构体 fd 字段
  - [x] SubTask 6.1: fs.no — file 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.2: io.no — reader 与 writer 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.3: bufio.no — reader 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.4: process.no — stdin-fd / stdout-fd / stderr-fd 字段 `i64` → `fd`
  - [x] SubTask 6.5: net/net.no — listener / conn / udp-conn 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.6: net/ws.no — ws-server / ws-server-conn / ws-client 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.7: net/server.no — 含 fd 的结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.8: net/sse.no — sse-client 及另两个结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.9: net/tls.no — tls-conn / tls-server-conn 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.10: net/unix.no — unix-listener / unix-conn 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.11: net/http.no — 两个含 `fd i64 = -1` 的结构体改为 `fd fd = -1`
  - [x] SubTask 6.12: net/http2.no — http2-conn 结构体 `fd i64` → `fd fd`
  - [x] SubTask 6.13: net/quic.no — quic-conn 结构体 `fd i64` → `fd fd`

- [x] Task 7: 标准库替换函数 fd 参数与返回值
  - [x] SubTask 7.1: io.no — reader.from-fd / writer.from-fd 参数 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.2: bufio.no — reader.init 参数 `(fd i64, ...)` → `(fd fd, ...)`
  - [x] SubTask 7.3: net/tls.no — tls-recv-n / tls-read-record / tls-send-raw 参数 `(fd i64, ...)` → `(fd fd, ...)`；tls-server-init 参数 `(fd i64)` → `(fd fd)`；tls-server-accept 参数 `(listen-fd i64)` → `(listen-fd fd)`；tls-server-listen 返回 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.4: net/server.no — http-server.fd-of 返回 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.5: net/unix.no — unix-listener.fd-of / unix-conn.fd-of 返回 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.6: net/net.no — listener.fd-of / conn.fd-of / udp-conn.fd-of 返回 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.7: net/dns.no — dns-dial 返回 `(fd i64)` → `(fd fd)`
  - [x] SubTask 7.8: net/proxy.no — proxy-connect / proxy-dial / proxy-dial-auth / proxy-config.connect / socks5-connect / socks5-dial 返回 `(fd i64)` → `(fd fd)`

- [x] Task 8: 更新 SKILL.md 文档
  - [x] SubTask 8.1: 在 `.agents/skills/nolang-syntax/SKILL.md` 的「Type Aliases & Union Types」节补充单具体类型别名 newtype 语义说明（别名与底层类型互斥、整数字面量例外、比较例外）
  - [x] SubTask 8.2: 在 SKILL.md 标准库 fs 模块说明中补充 `fd` 类型示例
  - [x] SubTask 8.3: 执行 `no vet` 验证标准库无新错误

- [x] Task 9: 验证与测试
  - [x] SubTask 9.1: 执行 `make no` 生成 no 二进制
  - [x] SubTask 9.2: 执行 `make lsp` 生成 LSP
  - [x] SubTask 9.3: 执行 `no vet` 验证标准库（src/std 全部通过）
  - [x] SubTask 9.4: 执行 `no vet` 验证测试文件（正向测试通过，负向测试报错符合预期）
  - [x] SubTask 9.5: 编写验证 .no 文件测试 newtype 语义（i64↔fd 互赋报错、字面量通过、fd 传 i64 参数报错），调试后保留

# Task Dependencies
- [Task 2] depends on [Task 1]（代码生成需要别名已注册）
- [Task 3] depends on [Task 1]（类型检查需要别名注册）
- [Task 4] depends on [Task 2]（内建函数签名变更需代码生成支持别名）
- [Task 5] depends on [Task 2]（标准库使用 fd 类型需代码生成能解析别名）
- [Task 6] depends on [Task 5]（结构体字段先有 fd 类型定义）
- [Task 7] depends on [Task 5]（函数签名先有 fd 类型定义）
- [Task 3]（newtype 检查）应在 [Task 4][Task 6][Task 7] 完成后启用，避免标准库因 i64/fd 混用报错
- [Task 8] depends on [Task 5]
- [Task 9] depends on [Task 3][Task 4][Task 6][Task 7][Task 8]

# 备注
- `no run`/`no test` 因工作树中无关变更（`src/std/net/server.no:282` 将 `conn-val.to-lower()` 改为 `it.to-lower()` 触发 LLVM IR 生成 bug，生成不存在的 `@err_SP_|_SP_nil.to-lower`）导致 LLVM 构建失败。该 bug 与 fd newtype spec 无关，属于其他无关变更引入的问题。
- fd newtype spec 本身的验证（`no vet src/std`、`no vet tests/fd-newtype.no`、`no vet tests/fd-newtype-negative.no`）全部通过：
  - 标准库 vet 全部通过
  - 正向测试 vet 通过（整數字面量賦值、fd 比較、fd 參數傳遞均合法）
  - 负向测试 vet 报错符合预期：`type errors: line 9, column 10: cannot assign i64 value to fd variable 'bad'`
