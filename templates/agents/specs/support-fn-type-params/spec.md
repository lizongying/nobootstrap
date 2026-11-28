# 支援函式型別參數 Spec

## Why
Nolang 目前不支援將函式作為參數型別（function type parameter）。此前在設計 `src/test/runner.no` 時嘗試 `test-run = (name str, fn ())` 失敗，因為 parser 的 `parseTypeExpression` 與 `isFunctionDefinition` 不接受 LPAREN 作為型別開頭，且 codegen 只有直接呼叫路徑、沒有間接呼叫（indirect call）能力。

此功能對回呼（callback）、事件處理、測試框架（如 `test-run`）、排序比較器等場景是必須的。目前 Nolang 透過 interface（如 `src/std/sort.no` 的 `ord`）間接模擬回呼，但這無法表達「任意函式簽章」並會污染命名空間。

## What Changes
- **新增 AST 節點 `FunctionType`**：表達 `fn (params) (results)` 型別，位於 `src/parser/ast.go`
- **擴充 `typeString`**：讓 `FunctionType` 在字串化時輸出可讀簽章（用於型別比對與錯誤訊息）
- **擴充 `parseTypeExpression`**：識別 `fn` 關鍵字作為函式型別起點（`fn` 目前已被 lexer 視為 IDENT，沿用此慣例，不需新增 token）
- **擴充 `isFunctionDefinition`**：在參數掃描循環中允許 `fn` IDENT 與其後的 LPAREN/RPAREN 巢狀結構通過
- **擴充 `parseFunctionBody` 的參數型別解析**：當參數型別位置讀到 `fn` 時，呼叫新的 `parseFunctionType` 子解析器
- **新增 LLVM 型別映射**：在 `src/build/llvm/types.go` 的 `mapToLLVMType` 將 `FunctionType` 映射為 LLVM 函式指標型別（`i64 (i64, ...)*`，因為 Nolang 採 void + by-reference 慣例，所有函式指標統一為 `void (...) *`）
- **新增間接呼叫路徑**：在 `src/build/llvm/call.go` 的 `generateCallExpression` 中，當被呼叫對象的型別為 `FunctionType` 時，生成 `call void %ptr(...)` 形式的間接呼叫，而非 `call void @name(...)`
- **擴充參數傳遞**：當函式參數型別為 `FunctionType` 時，將被傳入的函式名稱以 `@name` 取址後存入對應的局部變數（`%ptr = bitcast void (...)* @name to void (...)*`）
- **擴充 transpiler 型別檢查**：`substituteType`、`collectUnionNamesFromType`、`inferExprType` 新增 `*FunctionType` 分支
- **更新 `src/test/runner.no`**：恢復 `test-run = (name str, fn fn ()) (passed i64, failed i64)`，於 Phase 2 完成

### 不在本次範圍
- 匿名函式字面值（FunctionLiteral）作為引數傳遞（如 `test-run("x", () { ... })`）— 列為 Phase 2，但 Phase 1 需預留相容路徑
- 閉包（capture 變數）
- 函式型別作為回傳型別（雖然語法會支援，但 Phase 1 不驗證此用法）
- 多載（overloading）

## Impact
- Affected specs: `std-err-time-test-generics`（其 tasks.md 中 runner.no 的 `test-run` 被移除，需復原）
- Affected code:
  - `src/parser/ast.go` — 新增 `FunctionType` 結構與 `typeString` 分支
  - `src/parser/parser.go` — `parseTypeExpression`、`isFunctionDefinition`、`parseFunctionBody`、新增 `parseFunctionType`
  - `src/build/llvm/types.go` — `mapToLLVMType` 新增 FunctionType 分支
  - `src/build/llvm/call.go` — `generateCallExpression` 與 `generateCallArg` 新增間接呼叫與函式指標參數處理
  - `src/build/llvm/stmt.go` — 函式定義的參數型別為 FunctionType 時，正確配置棧空間
  - `src/build/transpiler.go` — `substituteType`、`collectUnionNamesFromType`、`inferExprType` 新增分支
  - `src/test/runner.no` — 復原 `test-run`
  - `tests/fn-type-params.no` — 新增測試檔（**BREAKING**：新增檔案，遵循專案「測試需保留」慣例）

## ADDED Requirements

### Requirement: 函式型別語法
系統 SHALL 支援以 `fn (param-list) (result-list)` 語法在型別位置宣告函式型別，其中 `param-list` 與 `result-list` 皆可為空。`fn` 為保留識別字（在型別位置時視為關鍵字）。

#### Scenario: 無參數無回傳值的函式型別
- **WHEN** 使用者宣告 `cb fn ()`
- **THEN** parser 將其解析為 `FunctionType{ Params: [], Results: [] }`

#### Scenario: 帶參數與回傳值的函式型別
- **WHEN** 使用者宣告 `cb fn (n i64) (r i64)`
- **THEN** parser 將其解析為 `FunctionType{ Params: [{Name:"n", Type:i64}], Results: [{Name:"r", Type:i64}] }`

#### Scenario: 省略回傳值列表
- **WHEN** 使用者宣告 `cb fn (n i64)`（無第二個 LPAREN）
- **THEN** parser 將其解析為 `FunctionType{ Params: [{Name:"n", Type:i64}], Results: [] }`

### Requirement: 函式型別作為參數
系統 SHALL 允許函式定義的參數型別為 `FunctionType`。

#### Scenario: 函式接受回呼
- **WHEN** 使用者宣告 `test-run = (name str, fn fn ()) (passed i64, failed i64) { ... }`
- **THEN** parser 成功解析該函式定義，`fn` 參數型別為 `FunctionType`
- **AND** codegen 為 `fn` 參數配置一個函式指標型別的局部變數

### Requirement: 函式指標傳遞
系統 SHALL 在呼叫帶有 FunctionType 參數的函式時，將具名函式取址為 `@name` 並以函式指標形式傳遞。

#### Scenario: 傳遞具名函式作為引數
- **GIVEN** 已定義 `greet = () { print('hi') }` 與 `test-run = (name str, fn fn ()) { fn() }`
- **WHEN** 使用者呼叫 `test-run('hello', greet)`
- **THEN** codegen 產生 `%ptr = bitcast void (...)* @greet to void (...)*`，隨後以 `%ptr` 作為引數傳入 `test-run`

### Requirement: 透過函式指標間接呼叫
系統 SHALL 在呼叫一個型別為 `FunctionType` 的變數時，產生 LLVM `call void %ptr(...)` 間接呼叫指令，而非直接呼叫 `@name`。

#### Scenario: 呼叫函式型別參數
- **GIVEN** 函式體內有敘述 `fn()`
- **WHERE** `fn` 的型別為 `FunctionType`
- **THEN** codegen 產生 `call void %fn(...)`，其中 `%fn` 為載入後的函式指標

### Requirement: 型別檢查相容性
系統 SHALL 在 transpiler 的型別檢查流程中正確處理 `FunctionType`，包含：
- `substituteType`：對 `*FunctionType` 原樣回傳（不做泛型替換）
- `collectUnionNamesFromType`：對 `*FunctionType` 不收集任何 union 名稱
- `inferExprType`：對 `*FunctionLiteral` 推導為對應的 `FunctionType`（Phase 2，Phase 1 可先回傳 `"fn"` 字串）

## MODIFIED Requirements

### Requirement: parseTypeExpression 支援的型別種類
原：支援 `NamedType`、`PointerType`、`SliceType`、`ArrayType`、`NullableType`。
改：另支援 `FunctionType`，當起首 token 為 IDENT 且 literal 為 `fn` 時，進入 `parseFunctionType` 子流程。

### Requirement: isFunctionDefinition 參數掃描
原：參數掃描循環只允許 IDENT、IN、INT、QUESTION、COMMA、LBRACKET、RBRACKET、ELLIPSIS、NEWLINE。
改：另允許 LPAREN 與 RPAREN 出現在 `fn` 之後的巢狀結構中。具體做法：當遇到 `fn` IDENT 時，進入子狀態消費隨後的 `(...)` 與選用的 `(...)` 回傳列表，再回到主掃描循環。

## REMOVED Requirements

### Requirement: runner.no test-run 移除
**Reason**: 此前因 Nolang 不支援函式型別參數而移除 `test-run`，本 spec 恢復其支援。
**Migration**: 在 `src/test/runner.no` 中恢復 `test-run` 定義，並更新 `tests/` 中相關測試使用之。
