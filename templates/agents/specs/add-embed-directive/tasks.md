# Tasks

- [x] Task 1: AST 与解析器支持 embed 注解
  - [x] SubTask 1.1: 在 `src/parser/ast.go` 的 `LetStatement` 结构体新增 `EmbedData []byte` 字段，用于存储编译期读取的文件字节
  - [x] SubTask 1.2: 在 `src/parser/parser.go` 的 `parseAnnotationSimpleValue` 中扩展对裸路径的支持——当 IDENT 后跟 `/` 或 `.` 时，将后续 IDENT/`/`/`.`/`-` token 拼接为完整路径字符串，返回 `AnnotationStringValue`
  - [x] SubTask 1.3: 确认 `attachAnnotations` 已将 `embed` 注解附加到后续 `LetStatement`（已有机制，仅需验证 `embed` key 不被误判为 FFI/平台键）

- [x] Task 2: Transpiler 读取 embed 文件
  - [x] SubTask 2.1: 在 `src/build/transpiler.go` 新增 `processEmbeds(program, sourcePath)` 函数，遍历 `program.Statements`，查找带 `embed` 注解的 `LetStatement`
  - [x] SubTask 2.2: 从注解提取路径（`AnnotationStringValue` 或 `AnnotationIdentValue`），相对于包根目录（`findPackageRootFromFile(sourcePath)`）解析路径
  - [x] SubTask 2.3: 读取文件字节填充 `ls.EmbedData`；文件不存在则记录编译错误
  - [x] SubTask 2.4: 在 `CompileTarget` 流程中解析后调用 `processEmbeds`

- [x] Task 3: LLVM 后端生成 embed 全局常量
  - [x] SubTask 3.1: 在 `src/build/llvm/generator.go` 的 `Generator` 结构体新增 `embedVars map[string]bool` 集合，在 `Generate` 初始化时创建
  - [x] SubTask 3.2: 在模块级全局变量发出循环中，检测 `ls.EmbedData != nil` 时：发出私有常量 `@.embed.<NAME> = private constant [N x i8] [c0, c1, ...]`，发出 `@<NAME> = global %vec { i64 N, i64 N, i8* getelementptr(@.embed.<NAME>, 0, 0) }`，加入 `embedVars` 和 `globalVars`
  - [x] SubTask 3.3: 在 `emitGlobalHeapFree` 中跳过 `embedVars` 中标记的变量（只读数据不释放）
  - [x] SubTask 3.4: 确保 `generateMainFunction` 中不对 embed 变量重复初始化（已在全局定义时完成）

- [x] Task 4: LSP/Vet 校验
  - [x] SubTask 4.1: 在 `src/build/transpiler.go` 新增 `ValidateEmbedAnnotations` 校验函数
  - [x] SubTask 4.2: 校验规则：embed 注解必须附加到 `[]byte` / `[N]byte` 类型声明；embed 注解不能与显式 Value 共存；文件必须存在
  - [x] SubTask 4.3: 在 `src/lsp/vet.go` 的 `VetFile` 中调用 `nbuild.ValidateEmbedAnnotations`

- [x] Task 5: 文档与 Skill 更新
  - [x] SubTask 5.1: 在 `docs/docs/lang/syntax.md` 的「註解系統」章节后新增「文件嵌入（`#{embed=...}`）」小节，包含语法、路径解析、只读语义、代码示例
  - [x] SubTask 5.2: 在 `docs/i18n/en/docusaurus-plugin-content-docs/current/lang/syntax.md` 对应位置新增英文版「File Embedding (`#{embed=...}`)」小节
  - [x] SubTask 5.3: 在 `.agents/skills/nolang-syntax/SKILL.md` 新增 embed 指令条目

- [x] Task 6: 测试
  - [x] SubTask 6.1: 在 `src/parser/syntax_test.go` 新增测试：解析 `#{embed='path'}` 和 `#{embed=path}` 注解并验证附加到 LetStatement
  - [x] SubTask 6.2: 在 `src/build/transpiler_test.go` 新增测试：processEmbeds 正确读取文件字节填充 EmbedData，文件不存在时报错
  - [x] SubTask 6.3: 创建测试资源文件 `tests/embed-test-asset.txt`（少量字节内容）
  - [x] SubTask 6.4: 创建端到端测试 `tests/embed.no`：嵌入资源文件，运行时验证 len 和首字节值
  - [x] SubTask 6.5: 执行 `make no` 构建成功；执行 `no vet` 无错误；运行端到端测试通过

# Task Dependencies

- Task 2 依赖 Task 1（需要 `EmbedData` 字段和路径解析）
- Task 3 依赖 Task 2（需要 `EmbedData` 已填充）
- Task 4 依赖 Task 1（需要注解解析能力）
- Task 5 无强依赖，可与 Task 2-4 并行
- Task 6 依赖 Task 1-5 全部完成
