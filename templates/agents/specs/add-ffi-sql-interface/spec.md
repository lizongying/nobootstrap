# FFI 與 SQL 介面重構 Spec

## Why
目前 Nolang 呼叫 C 函式需為每個函式編寫 Go-side builtin（ForwardFunc/CLibCall）並硬編碼 LLVM declare，無法在 `.no` 原始碼中直接宣告與呼叫 C 函式。這使得第三方 C 庫整合需要修改編譯器原始碼，門檻過高。

同時，`std/database/sql` 目前直接耦合 SQLite 實作，不符合「介面與驅動分離」的設計原則。

## What Changes
- **新增 FFI（Foreign Function Interface）**：`extern` 關鍵字，在 `.no` 檔案中宣告 C 函式簽名，編譯器自動生成 LLVM declare + 型別轉換
- **重構 `src/std/database/sql.no`**：改為純介面定義（結構體型別 + 方法契約文件），移除 SQLite 特定邏輯
- **新增 `example/sqlite-driver/`**：獨立 SQLite 驅動包，使用 FFI 直接呼叫 SQLite C API

### FFI 型別對照表

| FFI 型別 | C 型別 | LLVM IR | Nolang 儲存 | 輸入轉換 | 輸出轉換 |
|---------|--------|---------|------------|---------|---------|
| `i64` | `int64_t` | `i64` | `i64` | 無 | 無 |
| `i32` | `int` | `i32` | `i64` | `trunc i64→i32` | `sext i32→i64` |
| `f64` | `double` | `double` | `f64` | 無 | 無 |
| `str` | `char*` | `i8*` | `%str-long` | 提取 data 指標 | `strlen` + 構造 `%str-long` |
| `ptr` | `void*` | `i8*` | `i64` | `inttoptr i64→i8*` | `ptrtoint i8*→i64` |
| `bool` | `int` | `i32` | `i64` | `trunc i64→i32` | `icmp ne 0` + `zext i1→i64` |

### FFI 語法

```no
// extern 宣告外部 C 函式（無函式體）
extern sqlite3-open = (filename str, ppDb ptr) (rc i32)
extern sqlite3-close = (db ptr) (rc i32)
extern sqlite3-column-text = (stmt ptr, col i64) (s str)

// 呼叫方式與一般函式相同
rc = sqlite3-open(dsn, handle)
```

## Impact
- Affected specs: `std-database-sql`（前版 SQLite 直綁實作，本 spec 取代其架構）
- Affected code:
  - `src/lexer/token.go` — 新增 `EXTERN` keyword
  - `src/parser/ast.go` — 新增 `ExternStatement` 節點
  - `src/parser/parser.go` — 新增 `parseExternStatement`
  - `src/build/llvm/generator.go` — 收集 extern 宣告、發出 declare
  - `src/build/llvm/call.go` — extern 函式呼叫分派與型別轉換
  - `src/std/database/sql.no` — 重構為介面定義
  - `example/sqlite-driver/` — 新增獨立驅動包

## ADDED Requirements

### Requirement: FFI extern 宣告

系統 SHALL 支援 `extern` 關鍵字宣告外部 C 函式，語法為 `extern name = (params) (results)`，無函式體。

#### Scenario: 宣告並呼叫整數型 C 函式
- **WHEN** 使用者宣告 `extern c-add = (a i64, b i64) (r i64)` 並呼叫 `c-add(1, 2)`
- **THEN** 編譯器生成 `declare i64 @c-add(i64, i64)` 及 `call i64 @c-add(i64 1, i64 2)`

#### Scenario: 字串型別自動轉換
- **WHEN** 使用者宣告 `extern c-upper = (s str) (r str)` 並呼叫
- **THEN** 輸入時提取 `%str-long` 的 data 指標傳給 C；返回時 `strlen` + 構造 `%str-long`

#### Scenario: 指標型別自動轉換
- **WHEN** 使用者宣告 `extern c-alloc = (size i64) (p ptr)` 並呼叫
- **THEN** 返回的 `i8*` 經 `ptrtoint` 轉為 `i64` 儲存

#### Scenario: i32 型別自動截斷/擴展
- **WHEN** 使用者宣告 `extern c-rand = () (r i32)` 並呼叫
- **THEN** 返回的 `i32` 經 `sext` 擴展為 `i64`

### Requirement: SQL 介面定義

`std/database/sql` SHALL 定義共用結構體型別（`result`）與方法契約文件，不包含任何驅動特定實作。

#### Scenario: 介面包僅含型別定義
- **WHEN** 查看 `src/std/database/sql.no`
- **THEN** 僅包含 `result` 結構體定義與方法契墓註解，無 SQLite 特定常數或函式呼叫

### Requirement: SQLite 驅動獨立包

系統 SHALL 在 `example/sqlite-driver/` 提供獨立 SQLite 驅動包，使用 FFI 直接呼叫 SQLite C API。

#### Scenario: 驅動包自包含
- **WHEN** 使用者 `# /example/sqlite-driver/sqlite.open` 匯入驅動
- **THEN** 取得 `open` 函式，返回的 `db` 結構體具備 `close/exec/query/prepare` 方法

#### Scenario: 完整 CRUD 流程
- **WHEN** 使用者執行 open → exec(CREATE TABLE) → exec(INSERT) → query(SELECT) → scan → close
- **THEN** 所有操作透過 FFI 呼叫 SQLite C API 完成，無需 Go-side builtin

## MODIFIED Requirements

### Requirement: std/database/sql 模組
原 `std-database-sql` spec 將 SQLite 直接綁定到 std 庫。本 spec 改為：
- `std/database/sql.no` 僅定義 `result` 結構體與方法契約
- SQLite 實作移至 `example/sqlite-driver/`
- 前版的 Go builtin（`src/builtin/database.go`）保留不動，不做破壞性移除

## REMOVED Requirements

### Requirement: SQLite 特定邏輯從 std/database/sql 移除
**Reason**: SQLite 不再是 std 庫的硬依賴
**Migration**: 使用 `example/sqlite-driver/` 取代 `std/database/sql` 的 SQLite 功能
