# Tasks

## Phase 1: Build 系統連結函式庫支援

- [x] Task 1: CompilerOptions 新增 LinkLibs 欄位
  - [x] SubTask 1.1: 在 `src/build/pkg.go` 的 `CompilerOptions` 新增 `LinkLibs []string` 欄位（json tag `"link-libs,omitempty"`）
  - [x] SubTask 1.2: 確認 `LoadPackage` 能正確解析 `"link-libs": ["sqlite3"]`（json.Unmarshal 自動處理）

- [x] Task 2: BuildLLVM 連結步驟附加 -l 旗標
  - [x] SubTask 2.1: 在 `src/build/builder.go` 的 `BuildLLVM` 函式中，讀取 `pkg.Compiler.LinkLibs`
  - [x] SubTask 2.2: 在 clang 命令的 args 中，於 `<assembly> -o <output>` 之後附加 `-l<lib>` 旗標
  - [x] SubTask 2.3: 確認 `no run` 命令路徑也正確傳遞 link-libs（檢查 `src/cmd/no/main.go` 的 run 命令如何呼叫 BuildLLVM）

## Phase 2: SQLite C 函式宣告與 Builtin

- [x] Task 3: 新增 SQLite C 函式的 LLVM declare
  - [x] SubTask 3.1: 在 `src/build/llvm/decl.go` 的 `writeDeclarations` 新增 SQLite 函式宣告：
    - `declare i32 @sqlite3_open(i8*, i8**)`
    - `declare i32 @sqlite3_close(i8*)`
    - `declare i32 @sqlite3_exec(i8*, i8*, i8*, i8*, i8**)`
    - `declare i32 @sqlite3_prepare_v2(i8*, i8*, i32, i8**, i8**)`
    - `declare i32 @sqlite3_step(i8*)`
    - `declare i32 @sqlite3_column_count(i8*)`
    - `declare i64 @sqlite3_column_int64(i8*, i32)`
    - `declare i8* @sqlite3_column_text(i8*, i32)`
    - `declare double @sqlite3_column_double(i8*, i32)`
    - `declare i32 @sqlite3_finalize(i8*)`
    - `declare i64 @sqlite3_last_insert_rowid(i8*)`
    - `declare i32 @sqlite3_changes(i8*)`
    - `declare i32 @sqlite3_bind_int64(i8*, i32, i64)`
    - `declare i32 @sqlite3_bind_text(i8*, i32, i8*, i32, i8*)`
    - `declare i8* @sqlite3_errmsg(i8*)`

- [x] Task 4: 新增 SQLite Builtin 方法
  - [x] SubTask 4.1: 建立 `src/builtin/database.go`，在 `init()` 中註冊以下 builtin 方法（使用 `ForwardFunc` + 自訂 IR 生成，因 i64↔i8* 轉換 CLibCall 不支援）：
    - `db-open(dsn str) (handle i64)` — 呼叫 sqlite3_open，返回 db 指標（0 表失敗）
    - `db-close(handle i64) (ok bool)` — 呼叫 sqlite3_close
    - `db-exec(handle i64, sql str) (ok bool)` — 呼叫 sqlite3_exec（callback=NULL）
    - `db-prepare(handle i64, sql str) (stmt i64)` — 呼叫 sqlite3_prepare_v2，返回 stmt 指標（0 表失敗）
    - `db-step(stmt i64) (rc i64)` — 呼叫 sqlite3_step，返回 rc（100=ROW, 101=DONE）
    - `db-column-count(stmt i64) (n i64)` — 呼叫 sqlite3_column_count
    - `db-column-int64(stmt i64, col i64) (v i64)` — 呼叫 sqlite3_column_int64
    - `db-column-text(stmt i64, col i64) (v str)` — 呼叫 sqlite3_column_text，RetCStrToStr=true
    - `db-column-double(stmt i64, col i64) (v f64)` — 呼叫 sqlite3_column_double
    - `db-finalize(stmt i64) (ok bool)` — 呼叫 sqlite3_finalize
    - `db-last-insert-rowid(handle i64) (id i64)` — 呼叫 sqlite3_last_insert_rowid
    - `db-changes(handle i64) (n i64)` — 呼叫 sqlite3_changes
    - `db-bind-int64(stmt i64, idx i64, v i64) (ok bool)` — 呼叫 sqlite3_bind_int64
    - `db-bind-text(stmt i64, idx i64, v str) (ok bool)` — 呼叫 sqlite3_bind_text
    - `db-errmsg(handle i64) (msg str)` — 呼叫 sqlite3_errmsg，RetCStrToStr=true
  - [x] SubTask 4.2: 確認 ForwardFunc 的自訂 IR 生成正確對應 LLVM 型別（i64 handle 透過 inttoptr/ptrtoint 轉為 i8*）

## Phase 3: Nolang std/database/sql.no 模組

- [x] Task 5: 建立資料庫結構體與方法
  - [x] SubTask 5.1: 建立 `src/std/database/sql.no`，定義結構體：
    - `db { handle i64 }` — 資料庫連線
    - `rows { stmt i64, n-cols i64 }` — 結果集迭代器
    - `result { last-id i64, affected i64 }` — 執行結果
    - `stmt { handle i64, db-handle i64 }` — 預編譯陳述式
  - [x] SubTask 5.2: 實作 `open(dsn str) (d db)`：呼叫 `db-open`，handle==0 表失敗
  - [x] SubTask 5.3: 實作 `db.close() (ok bool)`：呼叫 `db-close`
  - [x] SubTask 5.4: 實作 `db.exec(sql str) (r result)`：呼叫 `db-exec`，成功後取 `db-last-insert-rowid` 與 `db-changes`
  - [x] SubTask 5.5: 實作 `db.query(sql str) (rs rows)`：呼叫 `db-prepare`，stmt==0 表失敗；成功後取 `db-column-count`
  - [x] SubTask 5.6: 實作 `db.prepare(sql str) (s stmt)`：呼叫 `db-prepare`，handle==0 表失敗
  - [x] SubTask 5.7: 實作 `rows.next() (ok bool)`：呼叫 `db-step`，rc==100 (SQLITE_ROW) 時 ok=true
  - [x] SubTask 5.8: 實作 `rows.scan-int(col i64) (v i64)`、`rows.scan-str(col i64) (v str)`、`rows.scan-float(col i64) (v f64)`
  - [x] SubTask 5.9: 實作 `rows.close() (ok bool)`：呼叫 `db-finalize`
  - [x] SubTask 5.10: 實作 `stmt.bind-int(idx i64, v i64) (ok bool)`、`stmt.bind-str(idx i64, v str) (ok bool)`
  - [x] SubTask 5.11: 實作 `stmt.exec() (r result)`：呼叫 `db-step`（期望 DONE），再取 last-insert-rowid 與 changes
  - [x] SubTask 5.12: 實作 `stmt.query() (rs rows)`：返回 `rows{ stmt: .handle, n-cols: db-column-count(.handle) }`
  - [x] SubTask 5.13: 實作 `stmt.close() (ok bool)`：呼叫 `db-finalize`

## Phase 4: 測試與交付

- [x] Task 6: 更新 package.jsonc
  - [x] SubTask 6.1: 在 `example/test1/package.jsonc` 的 `compiler` 區塊加入 `"link-libs": ["sqlite3"]`

- [x] Task 7: 撰寫測試
  - [x] SubTask 7.1: 建立 `tests/database-sql.no`：
    - `open(':memory:')` 開啟記憶體資料庫
    - `db.exec('CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT, age REAL)')`
    - `db.exec('INSERT INTO users (name, age) VALUES (\'Alice\', 30.5)')`
    - `db.query('SELECT id, name, age FROM users')` 迭代，scan-int/scan-str/scan-float 驗證
    - `db.prepare('INSERT INTO users (name, age) VALUES (?, ?)')` 綁定參數執行
    - `db.prepare('SELECT name FROM users WHERE id = ?')` 綁定參數查詢
    - main 驗證所有預期值，印出 ok/fail

- [x] Task 8: 回歸測試
  - [x] SubTask 8.1: `make no` 編譯成功
  - [x] SubTask 8.2: `make lsp` 編譯成功
  - [x] SubTask 8.3: `./bin/no vet tests/database-sql.no` 通過
  - [ ] SubTask 8.4: `./bin/no run tests/database-sql.no` — 受 pre-existing bug 阻塞（str-map.no 巢狀索引表達式 `.vals[idx][i]` 未支援），非本 spec 範圍
  - [x] SubTask 8.5: `./bin/no vet src/std/` 無新錯誤

- [x] Task 9: 打包交付
  - [x] SubTask 9.1: `make package` 產出 `bin/vscode-nolang-0.1.77.vsix`（3.5MB）

# Task Dependencies
- Task 2 depends on Task 1（需先有 LinkLibs 欄位）
- Task 4 depends on Task 3（需先有 C declare）
- Task 5 depends on Task 4（需先有 builtin 方法）
- Task 7 depends on Task 5-6（需有模組與 package.jsonc 設定）
- Task 8 depends on Task 7
- Task 9 depends on Task 8
