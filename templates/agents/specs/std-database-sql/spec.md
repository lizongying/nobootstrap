# std.database.sql 資料庫存取介面 Spec

## Why
Nolang 目前缺乏資料庫存取能力。本 spec 實作 `std/database/sql.no` 模組，以 SQLite 為後端，透過 C 綁定提供 `open`/`exec`/`query`/`scan` 等資料庫操作。SQLite 為最常見的嵌入式資料庫，macOS/Linux 系統通常已內建 libsqlite3。

## What Changes
- **新增 `src/std/database/sql.no`**：定義 `db`、`rows`、`result`、`stmt` 結構體與方法，包裝 SQLite C API
- **新增 `src/builtin/database.go`**：以 `CLibCall` 方式註冊 SQLite C 函式的 builtin 方法（`db-open`、`db-close`、`db-exec`、`db-prepare`、`db-step`、`db-column-count`、`db-column-int64`、`db-column-text`、`db-column-double`、`db-finalize`、`db-last-insert-rowid`、`db-changes`、`db-bind-int64`、`db-bind-text`、`db-errmsg`）
- **修改 `src/build/llvm/decl.go`**：新增 SQLite C 函式的 LLVM `declare` 語句
- **修改 `src/build/pkg.go`**：在 `CompilerOptions` 新增 `LinkLibs []string` 欄位（json tag `"link-libs"`）
- **修改 `src/build/builder.go`**：在 `BuildLLVM` 的 clang 連結步驟附加 `-l<lib>` 旗標
- **更新 `example/test1/package.jsonc`**：在 `compiler` 區塊加入 `"link-libs": ["sqlite3"]`
- **新增 `tests/database-sql.no`**：測試 open/exec/query/scan 完整流程

### 不在本次範圍
- 多資料庫驅動架構（driver 介面）
- 連線池
- 交易（transaction）的巢狀 savepoint
- 類型自動轉換（如掃描 int 列為 str）
- BLOB 二進位資料的掃描與綁定

## Impact
- Affected specs: 無
- Affected code:
  - `src/std/database/sql.no` — 新模組
  - `src/builtin/database.go` — 新檔案，SQLite builtin 方法
  - `src/build/llvm/decl.go` — 新增 SQLite declare 語句
  - `src/build/pkg.go` — `CompilerOptions` 新增 `LinkLibs` 欄位
  - `src/build/builder.go` — clang 連結步驟附加 link-libs
  - `example/test1/package.jsonc` — 新增 `"link-libs": ["sqlite3"]`
  - `tests/database-sql.no` — 新測試

## ADDED Requirements

### Requirement: 資料庫連線
系統 SHALL 提供以 `open(dsn str) (d ?db)` 開啟 SQLite 資料庫，dsn 為檔案路徑。

#### Scenario: 開啟記憶體資料庫
- **WHEN** 使用者呼叫 `open(':memory:')`
- **THEN** 回傳 `db{ handle: <非零指標> }`，後續可執行 SQL

#### Scenario: 開啟檔案資料庫
- **WHEN** 使用者呼叫 `open('/tmp/test.db')`
- **THEN** 回傳有效的 `db`，檔案不存在時自動建立

#### Scenario: 開啟失敗
- **WHEN** sqlite3_open 回傳非零
- **THEN** 回傳 `nil`

### Requirement: 執行 SQL
系統 SHALL 提供 `db.exec(sql str) (r result)` 執行無結果集的 SQL（CREATE/INSERT/UPDATE/DELETE）。

#### Scenario: 建表
- **WHEN** 使用者呼叫 `db.exec('CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)')`
- **THEN** 回傳 `result{ last-id: 0, affected: 0 }`

#### Scenario: 插入資料
- **WHEN** 使用者呼叫 `db.exec('INSERT INTO users (name) VALUES (\'Alice\')')`
- **THEN** 回傳 `result{ last-id: 1, affected: 1 }`

### Requirement: 查詢資料
系統 SHALL 提供 `db.query(sql str) (rs ?rows)` 查詢結果集。

#### Scenario: 查詢多列
- **GIVEN** 已插入 2 筆資料
- **WHEN** 使用者呼叫 `db.query('SELECT id, name FROM users')`
- **THEN** 回傳有效的 `rows`，`rows.next()` 可迭代 2 次

### Requirement: 掃描欄位值
系統 SHALL 提供型別特定的掃描方法，因 Nolang 不支援可變參數。

#### Scenario: 掃描整數
- **WHEN** 使用者呼叫 `rows.scan-int(0)`
- **THEN** 回傳該欄的 i64 值

#### Scenario: 掃描字串
- **WHEN** 使用者呼叫 `rows.scan-str(1)`
- **THEN** 回傳該欄的 str 值

#### Scenario: 掃描浮點數
- **WHEN** 使用者呼叫 `rows.scan-float(2)`
- **THEN** 回傳該欄的 f64 值

### Requirement: 預編譯陳述式
系統 SHALL 提供 `db.prepare(sql str) (s ?stmt)` 與繫結方法，支援參數化查詢。

#### Scenario: 繫結整數並執行
- **GIVEN** 已 `prepare('INSERT INTO users (id, name) VALUES (?, ?)')`
- **WHEN** 使用者呼叫 `stmt.bind-int(1, 42)` 與 `stmt.bind-str(2, 'Bob')` 後 `stmt.exec()`
- **THEN** 回傳 `result{ last-id: 42, affected: 1 }`

### Requirement: 關閉資源
系統 SHALL 提供 `db.close()`、`rows.close()`、`stmt.close()` 釋放底層資源。

#### Scenario: 關閉資料庫
- **WHEN** 使用者呼叫 `db.close()`
- **THEN** 回傳 `true`，sqlite3_handle 已釋放

### Requirement: 連結函式庫支援
系統 SHALL 在 package.jsonc 的 `compiler` 區塊支援 `link-libs` 陣列，於最終 clang 連結步驟附加 `-l<lib>` 旗標。

#### Scenario: 連結 sqlite3
- **GIVEN** package.jsonc 含 `"link-libs": ["sqlite3"]`
- **WHEN** 執行 `no run` 或 `no build`
- **THEN** clang 連結命令含 `-lsqlite3`

## MODIFIED Requirements

### Requirement: CompilerOptions 結構體
原：`CompilerOptions` 僅含 `AnonymousFnType bool`。
改：新增 `LinkLibs []string` 欄位（json tag `"link-libs,omitempty"`）。

### Requirement: BuildLLVM 連結步驟
原：clang 命令為 `clang <assembly> -o <output>`，不附加任何函式庫。
改：讀取 `pkg.Compiler.LinkLibs`，對每個函式庫名附加 `-l<lib>`。
