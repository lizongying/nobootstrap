# 文件嵌入（`#{embed=...}`）Spec

## Why

Nolang 缺少在编译期将外部文件（如图标、图片、配置、证书等二进制资源）嵌入到可执行文件中的能力。当前开发者只能通过运行时 `fs.read` 读取文件，既要求部署时携带额外资源文件，又增加了 I/O 开销。引入 `#{embed=...}` 指令可在编译期将文件内容嵌入为 `[]byte` 常量，类似 Go 的 `//go:embed`，实现单二进制分发。

## What Changes

- 新增 `#{embed='path/to/file'}` 注解指令，编译期读取指定文件并嵌入为 `[]byte` 常量
- 支持裸路径语法 `#{embed=assets/win-icon.ico}`（扩展注解值解析器，支持含 `/`、`.`、`-` 的路径）
- 路径相对于包根目录（`package.jsonc` 所在目录）解析；支持绝对路径
- 嵌入数据作为只读全局常量，不参与堆释放
- 在 LLVM 后端：发出私有 `[N x i8]` 常量全局，初始化 `%vec`（len/cap/data 指向常量）
- 在 LSP vet 中校验：embed 注解必须附加到 `[]byte` 声明、文件必须存在、不能与显式 Value 共存
- 在 formatter 中保留 embed 注解（已通过 `attachedAnnotations` 自动支持，无需额外改动）
- 文档更新：`syntax.md`（中/英）、`nolang-syntax` SKILL

## Impact

- Affected specs: 无（新功能）
- Affected code:
  - `src/parser/ast.go` — LetStatement 新增 `EmbedData []byte` 字段
  - `src/parser/parser.go` — 扩展 `parseAnnotationSimpleValue` 支持裸路径；embed 注解自动附加到 LetStatement（已有机制）
  - `src/build/transpiler.go` — 新增 post-parse pass，读取 embed 文件并填充 `EmbedData`
  - `src/build/llvm/generator.go` — 发出 `[N x i8]` 常量全局 + 初始化 `%vec`；标记 embed 变量不参与 `emitGlobalHeapFree`
  - `src/build/llvm/stmt.go` — `generateMainFunction` 中初始化 embed 变量的 vec 字段
  - `src/lsp/vet.go` — 新增 embed 校验规则
  - `docs/docs/lang/syntax.md` — 中文文档
  - `docs/i18n/en/docusaurus-plugin-content-docs/current/lang/syntax.md` — 英文文档
  - `.agents/skills/nolang-syntax/SKILL.md` — Skill 参考

## ADDED Requirements

### Requirement: 文件嵌入指令

系统 SHALL 支持通过 `#{embed='path'}` 或 `#{embed=path}` 注解在编译期将外部文件内容嵌入为 `[]byte` 常量。

#### Scenario: 基本嵌入

- **WHEN** 用户编写 `#{embed='assets/icon.ico'}` 后跟 `ICON []byte`
- **THEN** 编译器在编译期读取 `assets/icon.ico`（相对于包根目录），将文件字节嵌入为只读 `[]byte` 全局常量 `ICON`
- **AND** 运行时 `ICON` 的 len/cap 等于文件大小，data 指向嵌入的只读数据

#### Scenario: 裸路径语法

- **WHEN** 用户编写 `#{embed=assets/icon.ico}`（无引号）
- **THEN** 编译器等效处理，路径中允许 `/`、`.`、`-` 字符

#### Scenario: 路径解析

- **WHEN** embed 路径为相对路径
- **THEN** 相对于包根目录（`package.jsonc` 所在目录）解析
- **WHEN** embed 路径为绝对路径
- **THEN** 直接使用该绝对路径

#### Scenario: 访问嵌入数据

- **WHEN** 运行时访问嵌入变量的元素（如 `ICON[0]`）或长度（如 `len(ICON)`）
- **THEN** 返回正确的字节值和文件大小

#### Scenario: 文件不存在

- **WHEN** embed 指定的文件不存在
- **THEN** 编译报错：`embed: file not found: <path> (resolved: <resolved-path>)`

#### Scenario: 类型不匹配

- **WHEN** embed 注解附加到非 `[]byte` / `[N]byte` 类型的声明（如 `ICON str`）
- **THEN** 编译报错：`embed: only []byte / [N]byte declarations are supported, got <actual-type>`

#### Scenario: 与显式值冲突

- **WHEN** embed 注解附加的声明同时带有显式 Value（如 `ICON []byte = [1, 2, 3]`）
- **THEN** 编译报错：`embed: cannot combine with explicit value`

#### Scenario: 只读语义

- **WHEN** 嵌入变量的 data 指针指向只读全局常量
- **THEN** 程序退出时 `emitGlobalHeapFree` SHALL 跳过该变量，不执行 free
- **AND** 写入嵌入数据的行为是未定义的（与 Go `//go:embed` 语义一致）

### Requirement: LSP/Vet 校验

LSP vet 和 `no vet` SHALL 对 embed 指令进行编译期校验。

#### Scenario: vet 检测 embed 错误

- **WHEN** 执行 `no vet` 且源码包含错误的 embed 用法
- **THEN** 输出对应的错误诊断（文件不存在、类型不匹配、与显式值冲突）

### Requirement: 文档与 Skill 更新

文档 SHALL 记录 embed 指令的语法、路径解析规则和只读语义。

#### Scenario: 文档包含 embed 章节

- **WHEN** 查阅 `syntax.md`（中/英）和 `nolang-syntax` SKILL
- **THEN** 包含 embed 指令的语法说明、代码示例和注意事项
