# Checklist

## Phase 1: Build 系統連結函式庫支援

- [x] `src/build/pkg.go` 的 `CompilerOptions` 新增 `LinkLibs []string`（json tag `"link-libs,omitempty"`）
- [x] `LoadPackage` 能正確解析 `"link-libs": ["sqlite3"]`
- [x] `src/build/builder.go` 的 `BuildLLVM` 讀取 `pkg.Compiler.LinkLibs`
- [x] clang 連結命令附加 `-l<lib>` 旗標
- [x] `no run` 命令路徑正確傳遞 link-libs

## Phase 2: SQLite C 函式宣告與 Builtin

- [x] `src/build/llvm/decl.go` 新增 15 個 SQLite C 函式的 LLVM declare
- [x] `src/builtin/database.go` 已建立，註冊 15 個 builtin 方法
- [x] `db-open` 正確呼叫 sqlite3_open，返回 handle（0 表失敗）
- [x] `db-close` 正確呼叫 sqlite3_close
- [x] `db-exec` 正確呼叫 sqlite3_exec（callback=NULL）
- [x] `db-prepare` 正確呼叫 sqlite3_prepare_v2，返回 stmt handle
- [x] `db-step` 正確呼叫 sqlite3_step，返回 rc
- [x] `db-column-count` 正確呼叫 sqlite3_column_count
- [x] `db-column-int64` 正確呼叫 sqlite3_column_int64
- [x] `db-column-text` 正確呼叫 sqlite3_column_text，RetCStrToStr=true
- [x] `db-column-double` 正確呼叫 sqlite3_column_double
- [x] `db-finalize` 正確呼叫 sqlite3_finalize
- [x] `db-last-insert-rowid` 正確呼叫 sqlite3_last_insert_rowid
- [x] `db-changes` 正確呼叫 sqlite3_changes
- [x] `db-bind-int64` 正確呼叫 sqlite3_bind_int64
- [x] `db-bind-text` 正確呼叫 sqlite3_bind_text
- [x] `db-errmsg` 正確呼叫 sqlite3_errmsg，RetCStrToStr=true

## Phase 3: Nolang std/database/sql.no 模組

- [x] `src/std/database/sql.no` 已建立
- [x] `db` 結構體定義正確（handle i64）
- [x] `rows` 結構體定義正確（stmt i64, n-cols i64）
- [x] `result` 結構體定義正確（last-id i64, affected i64）
- [x] `stmt` 結構體定義正確（handle i64, db-handle i64）
- [x] `open(dsn str) (d db)` 正確包裝 db-open（handle==0 表失敗）
- [x] `db.close() (ok bool)` 正確包裝 db-close
- [x] `db.exec(sql str) (r result)` 正確包裝 db-exec + db-last-insert-rowid + db-changes
- [x] `db.query(sql str) (rs rows)` 正確包裝 db-prepare + db-column-count
- [x] `db.prepare(sql str) (s stmt)` 正確包裝 db-prepare
- [x] `rows.next() (ok bool)` 正確判斷 db-step rc==100
- [x] `rows.scan-int(col i64) (v i64)` 正確包裝 db-column-int64
- [x] `rows.scan-str(col i64) (v str)` 正確包裝 db-column-text
- [x] `rows.scan-float(col i64) (v f64)` 正確包裝 db-column-double
- [x] `rows.close() (ok bool)` 正確包裝 db-finalize
- [x] `stmt.bind-int(idx i64, v i64) (ok bool)` 正確包裝 db-bind-int64
- [x] `stmt.bind-str(idx i64, v str) (ok bool)` 正確包裝 db-bind-text
- [x] `stmt.exec() (r result)` 正確呼叫 db-step + db-last-insert-rowid + db-changes
- [x] `stmt.query() (rs rows)` 正確返回 rows
- [x] `stmt.close() (ok bool)` 正確包裝 db-finalize

## Phase 4: 測試與交付

- [x] `example/test1/package.jsonc` 含 `"link-libs": ["sqlite3"]`
- [x] `tests/database-sql.no` 已建立
- [x] 測試覆蓋 open/exec/query/scan 完整流程
- [x] 測試覆蓋 prepare/bind 參數化查詢
- [x] `make no` 編譯成功
- [x] `make lsp` 編譯成功
- [x] `./bin/no vet tests/database-sql.no` 通過
- [ ] `./bin/no run tests/database-sql.no` — 受 pre-existing bug 阻塞（str-map.no 巢狀索引表達式 `.vals[idx][i]` 未支援），非本 spec 範圍
- [x] `./bin/no vet src/std/` 無新錯誤
- [x] `make package` 產出 `bin/vscode-nolang-0.1.77.vsix`（3.5MB）

## 附帶修復的 pre-existing bugs

- [x] 負整數常量（如 `FNV-OFFSET = -3750763034362895579`）未發出 LLVM global（`src/build/llvm/generator.go` 新增 `intConstValue` 處理 PrefixExpression）
- [x] 結構體陣列欄位讀取時對 struct 型別執行 `zext`（`src/build/llvm/expr.go` — struct 元素返回指標）
- [x] 結構體陣列欄位寫入時對 struct 型別執行 `trunc`（`src/build/llvm/expr.go` — struct 元素直接 store）
