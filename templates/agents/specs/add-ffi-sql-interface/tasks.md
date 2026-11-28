# Tasks

- [x] Task 1: FFI 語法基礎 — Lexer 與 Parser
  - [x] SubTask 1.1: `src/lexer/token.go` 新增 `EXTERN` TokenType，註冊 `"extern": EXTERN` 到 keywords map
  - [x] SubTask 1.2: `src/parser/ast.go` 新增 `ExternStatement` 節點（Name, Parameters, Results, CommentedNode），實作 `statementNode()`/`Pos()`/`EndPos()`
  - [x] SubTask 1.3: `src/parser/parser.go` 在 `parseStatement` switch 新增 `case lexer.EXTERN: return p.parseExternStatement()`
  - [x] SubTask 1.4: 實作 `parseExternStatement`：解析 `extern name = (params) (results)`，支援 FFI 型別 `str`/`ptr`/`i64`/`i32`/`f64`/`bool`/`pptr`
  - [x] SubTask 1.5: 擴充 `parsePointerType` 支援 `ptr` 單獨使用（無括號）作為 opaque pointer 型別；`lexer.EXTERN` 加入 `isStatementBoundary()`

- [x] Task 2: FFI 程式碼生成 — LLVM declare 與呼叫
  - [x] SubTask 2.1: `src/build/llvm/generator.go` 新增 `externFuncs` map 收集 extern 宣告（名稱→參數/返回型別）
  - [x] SubTask 2.2: 在 `Generate` 流程中解析 `ExternStatement` 節點，填充 `externFuncs`
  - [x] SubTask 2.3: 在 IR 輸出末尾為每個 extern 函式發出 LLVM `declare`（`sortedExternNames()` 排序）
  - [x] SubTask 2.4: `src/build/llvm/call.go` 在 `generateCallExpression` 中檢查 callee 是否為 extern 函式，若是指派到 `callExtern`（先於 builtin 檢查）
  - [x] SubTask 2.5: 實作 `callExtern`：依 FFI 型別對照表生成型別轉換 LLVM IR
    - `str` 輸入：`makeNullTerminatedStr` + `strExprDataPtr`
    - `str` 輸出：`strlen` + `insertvalue %str-long`
    - `ptr` 輸入：`inttoptr i64→i8*`
    - `ptr` 輸出：`ptrtoint i8*→i64`
    - `i32` 輸入：`trunc i64→i32`
    - `i32` 輸出：`sext i32→i64`
    - `bool` 輸出：`icmp ne 0` + `zext i1→i64`
    - `pptr` 輸入：`alloca i8*`，傳 `i8**`，呼叫後 `load`+`ptrtoint`+`store` 回寫呼叫端變數

- [x] Task 3: 重構 std/database/sql.no 為介面定義
  - [x] SubTask 3.1: `src/std/database/sql.no` 移除 SQLite 特定常數（`SQLITE-ROW`/`SQLITE-DONE`）與所有方法實作
  - [x] SubTask 3.2: 僅保留 `result` 結構體定義
  - [x] SubTask 3.3: 加入方法契約註解（`db`/`rows`/`stmt` 的方法簽名文件）
  - [x] SubTask 3.4: `./bin/no vet src/std/database/sql.no` 通過

- [x] Task 4: 建立 example/sqlite-driver/ 獨立包
  - [x] SubTask 4.1: 建立 `example/sqlite-driver/package.jsonc`（含 `"link-libs": ["sqlite3"]`）
  - [x] SubTask 4.2: 建立 `example/sqlite-driver/sqlite.no`，使用 `extern` 宣告 15 個 SQLite C 函式
  - [x] SubTask 4.3: 實作結構體 `db { handle i64 }`、`rows { stmt i64, n-cols i64 }`、`stmt { handle i64, db-handle i64 }`
  - [x] SubTask 4.4: 實作 `open(dsn str) (d db)` — 呼叫 `sqlite3-open`，需處理 `ptr` 輸出參數
  - [x] SubTask 4.5: 實作 `db.close/exec/query/prepare` 方法
  - [x] SubTask 4.6: 實作 `rows.next/scan-int/scan-str/scan-float/close` 方法
  - [x] SubTask 4.7: 實作 `stmt.bind-int/bind-str/exec/query/close` 方法
  - [x] SubTask 4.8: `./bin/no vet example/sqlite-driver/sqlite.no` 通過

- [x] Task 5: 撰寫測試
  - [x] SubTask 5.1: 建立 `tests/ffi-sqlite.no`：open → create table → insert → query/scan → prepare/bind → close 完整流程
  - [x] SubTask 5.2: `./bin/no vet tests/ffi-sqlite.no` 通過

- [x] Task 6: 回歸測試
  - [x] SubTask 6.1: `make no` 編譯成功
  - [x] SubTask 6.2: `make lsp` 編譯成功
  - [x] SubTask 6.3: `./bin/no vet src/std/` 無新錯誤
  - [x] SubTask 6.4: `./bin/no vet example/sqlite-driver/` 通過

- [x] Task 7: 打包交付
  - [x] SubTask 7.1: `make package` 產出 `bin/vscode-nolang-*.vsix`

# Task Dependencies
- [Task 2] depends on [Task 1]
- [Task 3] depends on [Task 1]（vet 需要 extern 語法支援）
- [Task 4] depends on [Task 2]（驅動使用 FFI 呼叫）
- [Task 5] depends on [Task 4]
- [Task 6] depends on [Task 5]
- [Task 7] depends on [Task 6]
