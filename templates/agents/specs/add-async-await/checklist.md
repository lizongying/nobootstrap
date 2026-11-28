# Checklist

- [x] `src/lexer/token.go` 新增 `RUN` 和 `AWY` token 類型，並在 `keywords` map 中註冊
- [x] `src/parser/ast.go` 新增 `RunExpression` 和 `AwaitExpression` AST 節點，含 `expressionNode()`/`Pos()`/`EndPos()`
- [x] `src/parser/parser.go` 的 `parseExpression` 能正確解析 `run <call-expr>` 和 `awy <expr>`
- [x] `src/build/llvm/generator.go` 輸出 `%task = type { i64, i8* }` 類型定義，新增 `taskResultTypes` 映射
- [x] `src/build/llvm/decl.go` 包含 `pthread_create` 和 `pthread_join` 的 LLVM declare
- [x] `run` 表達式生成正確的 wrapper 函數、參數打包、`pthread_create` 調用，返回 `%task` 值
- [x] `awy` 表達式生成 `pthread_join` 調用，從 result-ptr 加載並返回結果
- [x] `exprResultLLVMType` 對 `RunExpression` 返回 `"%task"`，對 `AwaitExpression` 返回正確的結果類型
- [x] `src/build/builder.go` 預設連結 `-lpthread`
- [x] `src/fmt/formatter.go` 能正確格式化 `run`/`awy` 表達式
- [x] `no vet` 對 `run` 調用非 `-async` 結尾函數時發出警告
- [x] `tests/async.no` 測試通過：基本 run/awy、並發多任務、內聯等待
- [x] `make no` 構建成功
- [x] `make lsp` 構建成功
- [x] `make package` 打包成功
