# Checklist

## Phase 1: FFI 語法基礎

- [x] `src/lexer/token.go` 新增 `EXTERN` TokenType 與 keywords map 條目
- [x] `src/parser/ast.go` 新增 `ExternStatement` 節點結構體與方法
- [x] `src/parser/parser.go` `parseStatement` switch 含 `case lexer.EXTERN`
- [x] `parseExternStatement` 正確解析 `extern name = (params) (results)` 語法
- [x] `parsePointerType` 支援 `ptr` 單獨使用（無括號）作為 opaque pointer
- [x] extern 宣告支援 FFI 型別：`str`/`ptr`/`i64`/`i32`/`f64`/`bool`

## Phase 2: FFI 程式碼生成

- [x] `generator.go` 新增 `externFuncs` map 收集 extern 宣告
- [x] `Generate` 流程正確解析 `ExternStatement` 並填充 `externFuncs`
- [x] 每個 extern 函式發出對應的 LLVM `declare`（含正確的參數/返回型別）
- [x] `call.go` 在 `generateCallExpression` 中識別 extern 函式呼叫
- [x] `callExtern` 正確處理 `str` 輸入（提取 data 指標）
- [x] `callExtern` 正確處理 `str` 輸出（strlen + 構造 %str-long）
- [x] `callExtern` 正確處理 `ptr` 輸入（inttoptr i64→i8*）
- [x] `callExtern` 正確處理 `ptr` 輸出（ptrtoint i8*→i64）
- [x] `callExtern` 正確處理 `i32` 輸入（trunc i64→i32）
- [x] `callExtern` 正確處理 `i32` 輸出（sext i32→i64）
- [x] `callExtern` 正確處理 `bool` 輸出（icmp ne 0 + zext i1→i64）

## Phase 3: SQL 介面重構

- [x] `src/std/database/sql.no` 不含 SQLite 特定常數
- [x] `src/std/database/sql.no` 不含方法實作
- [x] `src/std/database/sql.no` 含 `result` 結構體定義
- [x] `src/std/database/sql.no` 含方法契約註解
- [x] `./bin/no vet src/std/database/sql.no` 通過

## Phase 4: SQLite 驅動獨立包

- [x] `example/sqlite-driver/package.jsonc` 含 `"link-libs": ["sqlite3"]`
- [x] `example/sqlite-driver/sqlite.no` 含 15 個 `extern` SQLite C 函式宣告
- [x] `db`/`rows`/`stmt` 結構體定義正確
- [x] `open(dsn str) (d db)` 正確呼叫 `sqlite3-open`
- [x] `db.close/exec/query/prepare` 方法正確實作
- [x] `rows.next/scan-int/scan-str/scan-float/close` 方法正確實作
- [x] `stmt.bind-int/bind-str/exec/query/close` 方法正確實作
- [x] `./bin/no vet example/sqlite-driver/sqlite.no` 通過

## Phase 5: 測試

- [x] `tests/ffi-sqlite.no` 覆蓋 open/exec/query/scan 流程
- [x] `tests/ffi-sqlite.no` 覆蓋 prepare/bind 參數化查詢
- [x] `./bin/no vet tests/ffi-sqlite.no` 通過

## Phase 6: 回歸測試

- [x] `make no` 編譯成功
- [x] `make lsp` 編譯成功
- [x] `./bin/no vet src/std/` 無新錯誤
- [x] `./bin/no vet example/sqlite-driver/` 通過

## Phase 7: 打包

- [x] `make package` 產出 `bin/vscode-nolang-*.vsix`

## 清理工作（完成）

- [x] 移除 call.go / generator.go / stmt.go 中的 DEBUG print 語句
- [x] 移除 call_stdlib.go 中已廢棄的 `callDatabase` 函式（338 行）及其在 call.go 的呼叫點
- [x] 移除三個檔案中因此未使用的 `os` import
- [x] 更新 stmt.go 中引用 `callDatabase` 的過時註解
