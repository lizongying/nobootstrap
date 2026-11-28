# 修復 arrayElemTypes 作用域污染 Spec

## Why

`/Users/lizongying/IdeaProjects/benchmarks-no` 中的 13 個 Nolang benchmark 全部編譯失敗。
追查後發現根本原因是 Nolang 編譯器本身的 bug：`Generator.arrayElemTypes` 是一個扁平 map，
沒有作用域隔離機制。當編譯標準庫函數（如 `rsa.no` 的 `bn-add(c []i64)`）時，函數參數註冊
會覆蓋模組級同名變數（如使用者 `main.no` 的 `c []str`），導致後續 `vec-push` codegen
錯誤地把字串指標當成 i64 來 store，產生 LLVM IR 型別不匹配錯誤：
`'%str-longlit.X' defined with type 'ptr' but expected 'i64'`。

此 bug 不僅阻擋 benchmarks-no 全部 13 個 benchmark 的編譯，也會影響任何「模組級切片變數名
與標準庫函數參數名相同」的程式碼。

## What Changes

- **`src/build/llvm/generator.go`**：
  - `Generator` struct 新增 `moduleArrayElemTypes map[string]string` 欄位
  - `Generate` 函數在 `collectVarDecls` 完成後備份模組級 `arrayElemTypes` 到 `moduleArrayElemTypes`
- **`src/build/llvm/stmt.go`**：
  - `generateFunctionDefinition` 在進入函數時重置 `arrayElemTypes` 並從 `moduleArrayElemTypes` 還原
  - `generateMainFunction` 同樣重置並還原 `arrayElemTypes`
- **`src/build/llvm/call.go`**：
  - 移除 `vec-push` codegen 路徑中的 `DEBUG vec-push` debug print（line 2847）

## Impact

- **Affected specs**：無（此為獨立 bug 修復）
- **Affected code**：
  - `src/build/llvm/generator.go`（新增 `moduleArrayElemTypes` 欄位與備份邏輯）
  - `src/build/llvm/stmt.go`（`generateFunctionDefinition` 與 `generateMainFunction` 新增重置/還原邏輯）
  - `src/build/llvm/call.go`（移除 debug print）
- **驗證目標**：
  - `benchmarks-no` 全部 13 個 benchmark 可成功編譯
  - 既有測試套件 (`go test ./parser/... ./build/... ./lsp/...`) 無回歸

## ADDED Requirements

### Requirement: arrayElemTypes 作用域隔離

`Generator.arrayElemTypes` SHALL 在進入每個函數（含 `generateFunctionDefinition` 與
`generateMainFunction`）時重置為模組級備份，避免函數參數註冊污染模組級狀態。

#### Scenario: 標準庫函數參數不污染模組級變數
- **WHEN** 模組級宣告 `c []str = with-cap(4)` 且標準庫函數 `bn-add(c []i64)` 被編譯
- **THEN** `bn-add` 函數生成結束後，`g.arrayElemTypes["c"]` 仍為 `"%str-long"`（模組級值）
- **AND** 後續 `c.push('a')` 的 codegen 正確生成 `store %str-long %str-longlit.X, %str-long* %vp.elem.X`

#### Scenario: 函數內參數仍可在函數體內使用
- **WHEN** 函數 `bn-add(c []i64)` 內存取 `c[i]`
- **THEN** 函數體內 `g.arrayElemTypes["c"]` 為 `"i64"`（函數參數值）
- **AND** `c[i]` 的 codegen 正確生成 `load i64`

### Requirement: 模組級 arrayElemTypes 備份

`Generate` 函數 SHALL 在 `collectVarDecls` 完成後將 `arrayElemTypes` 複製到
`moduleArrayElemTypes`，作為後續函數進入時還原的資料來源。

#### Scenario: 備份時機
- **WHEN** `Generate` 完成 `collectVarDecls` 蒐集模組級變數型別
- **THEN** `g.moduleArrayElemTypes` 包含所有模組級切片/陣列變數的元素型別
- **AND** 後續函數生成可透過 `moduleArrayElemTypes` 還原模組級狀態

## MODIFIED Requirements

### Requirement: generateFunctionDefinition 狀態重置

原：`generateFunctionDefinition` 重置 `varTypes`、`funcLocalNames` 等 per-function map，
但**未重置** `arrayElemTypes`，導致函數參數註冊永久污染模組級狀態。

改：`generateFunctionDefinition` 在重置其他 map 後，也重置 `arrayElemTypes` 為空 map，
然後從 `moduleArrayElemTypes` 還原模組級項目，與 `varTypes`/`moduleVarTypes` 的現有模式對齊。

### Requirement: generateMainFunction 狀態重置

原：`generateMainFunction` 不重置 `arrayElemTypes`。

改：`generateMainFunction` 在進入時也重置 `arrayElemTypes` 並從 `moduleArrayElemTypes`
還原（與 `generateFunctionDefinition` 對稱），確保 `@main` wrapper 內使用模組級狀態。

## REMOVED Requirements

### Requirement: vec-push debug print
**Reason**：`call.go:2847` 的 `DEBUG vec-push` debug print 為調試用途，不應保留於正式程式碼。
**Migration**：直接移除，無需替代方案；如需除錯可透過 `NOLANG_LSP_DEBUG` 環境變數啟用日誌。
