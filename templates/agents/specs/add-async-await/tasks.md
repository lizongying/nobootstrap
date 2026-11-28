# Tasks

- [x] Task 1: 詞法分析器 — 新增 `RUN` 和 `AWY` token
  - [x] 在 `src/lexer/token.go` 新增 `RUN` 和 `AWY` TokenType 常量
  - [x] 在 `tokenNames` map 中註冊名稱
  - [x] 在 `keywords` map 中註冊 `"run": RUN` 和 `"awy": AWY`

- [x] Task 2: AST 節點 — 新增 `RunExpression` 和 `AwaitExpression`
  - [x] 在 `src/parser/ast.go` 新增 `RunExpression` struct（包含 `CallExpression` 欄位）
  - [x] 新增 `AwaitExpression` struct（包含 `Right Expression` 欄位）
  - [x] 實現 `expressionNode()`、`Pos()`、`EndPos()` 方法

- [x] Task 3: 解析器 — 解析 `run` 和 `awy` 前綴表達式
  - [x] 在 `parseExpression` 的 switch 中新增 `lexer.RUN` 和 `lexer.AWY` case
  - [x] `RUN`: 消耗 `run` token，解析後續 CallExpression，包裝為 `RunExpression`
  - [x] `AWY`: 消耗 `awy` token，解析後續表達式，包裝為 `AwaitExpression`

- [x] Task 4: LLVM 類型與聲明 — 定義 `%task` 類型和 pthread 聲明
  - [x] 在 `Generator` struct 新增 `taskResultTypes map[string]string`（變數名 → 結果 LLVM 類型）
  - [x] 在 `Generate` 方法中輸出 `%task = type { i64, i8* }` 類型定義
  - [x] 在 `decl.go` 新增 `pthread_create` 和 `pthread_join` 聲明

- [x] Task 5: run 代碼生成 — 生成 pthread 線程啟動代碼
  - [x] 新增 `generateRunExpression` 方法
  - [x] 提取 CallExpression 的函數名和參數
  - [x] 為每個 run 站點生成專用的 wrapper 函數（解包參數、調用目標、存儲結果）
  - [x] 生成 args 結構體 alloca、參數打包
  - [x] 生成 `pthread_create` 調用，返回 `%task` 值
  - [x] 在 `generateExprWithSB` 中註冊 `*RunExpression` 分支

- [x] Task 6: awy 代碼生成 — 生成 pthread 線程等待代碼
  - [x] 新增 `generateAwaitExpression` 方法
  - [x] 評估表達式取得 `%task` 值
  - [x] 生成 `pthread_join` 調用
  - [x] 從 `result-ptr` 加載結果並返回
  - [x] 在 `generateExprWithSB` 中註冊 `*AwaitExpression` 分支

- [x] Task 7: 類型推導 — 跟蹤 task 變數的結果類型
  - [x] 在 `exprResultLLVMType` 中為 `RunExpression` 返回 `"%task"`
  - [x] 在 `RunExpression` 代碼生成中，查找被調用函數的返回類型，存入 `taskResultTypes`
  - [x] 在 `AwaitExpression` 類型推導中，從 `taskResultTypes` 獲取結果類型

- [x] Task 8: 連結配置 — 預設連結 pthread
  - [x] 在 `src/build/builder.go` 的 `linkLibs` 中追加 `"pthread"`

- [x] Task 9: 格式化器 — 支援 `run`/`awy` 表達式
  - [x] 在 `src/fmt/formatter.go` 中新增 `RunExpression` 和 `AwaitExpression` 的格式化分支
  - [x] `run` 後加空格再接表達式
  - [x] `awy` 後加空格再接表達式

- [x] Task 10: no vet 警告 — 對非 `-async` 函數發出警告
  - [x] 在 vet 邏輯中檢查 `run` 調用的函數名是否以 `-async` 結尾
  - [x] 不合規時輸出警告訊息

- [x] Task 11: 測試 — 編寫異步測試
  - [x] 建立 `tests/async.no` 測試文件
  - [x] 測試基本 run/awy 流程
  - [x] 測試並發多任務
  - [x] 測試內聯等待（awy run ...）

# Task Dependencies
- Task 2 依賴 Task 1（需要 token 類型）
- Task 3 依賴 Task 1 和 Task 2（需要 token 和 AST 節點）
- Task 5 和 Task 6 依賴 Task 3 和 Task 4（需要解析器和類型定義）
- Task 7 依賴 Task 5（需要 run 代碼生成中記錄的類型）
- Task 9 依賴 Task 3（需要解析器產出 AST）
- Task 10 依賴 Task 3
- Task 11 依賴 Task 5、Task 6、Task 8（需要完整代碼生成和連結）
