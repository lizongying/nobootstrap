# 函式型別參數開關與具名函式型別 Spec

## Why
目前 Nolang 的函式型別參數（如 `cb ()()`）一律以匿名形式內嵌於參數列表中。這在大型專案中降低可讀性：同一簽章重複出現、無法複用、簽章變更需逐一修改。此外，匿名函式型別語法（`(params)(results)`）與函式呼叫語法有歧義風險，應以編譯器開關控制是否啟用。

本 spec 新增：
1. package.jsonc 的 `compiler` 區塊新增 `anonymous-fn-type` 開關（預設 `false`）
2. 具名函式型別定義語法：`test-cb = ()` 或 `test-cb = (i64)(i64)`
3. 具名函式型別作為參數型別使用：`run-suite = (setup test-cb, teardown test-cb) {}`

## What Changes
- **新增 `CompilerOptions` 結構體**於 `src/build/pkg.go`，含 `AnonymousFnType bool` 欄位（json tag `"anonymous-fn-type"`），並在 `Package` 結構體新增 `Compiler CompilerOptions` 欄位
- **傳遞開關至 parser**：`BuildFile`/`VetFile` 讀取 `pkg.Compiler.AnonymousFnType`，透過 `Parser` 的新欄位 `AllowAnonymousFnType bool` 傳遞
- **parser 開關控制**：`parseParamTypeAfterName` 的 LPAREN 分支僅在 `AllowAnonymousFnType == true` 時觸發；`parseTypeExpression` 的 LPAREN 分支始終啟用（型別別名右側的函式型別不受開關限制）
- **新增具名函式型別定義語法**：`name = (params)(results)?`（頂層，`IDENT = LPAREN` 且非函式定義時，解析為 TypeAlias）
- **修改 `looksLikeTypeAlias` 或 `parseStatement`**：當 `IDENT = LPAREN` 且 `isFunctionDefinition()` 回傳 false 時，嘗試解析為具名函式型別定義
- **型別解析**：在 transpiler/generator 中新增 `fnTypeAliases map[string]*parser.FunctionType`，當參數型別為 `NamedType` 且名稱存在於此 map 時，將其解析為對應的 `FunctionType`（用於 `varFnTypes` 註冊與間接呼叫）
- **更新 `example/test1/package.jsonc`**：在 `compiler` 區塊加入 `"anonymous-fn-type": false`
- **BREAKING**：預設關閉匿名函式型別參數。使用 `cb ()()` 語法需在 package.jsonc 中設定 `"anonymous-fn-type": true`

### 不在本次範圍
- 匿名函式字面值（FunctionLiteral）作為引數傳遞
- 閉包（capture 變數）
- 函式型別作為回傳型別
- 名稱省略的常規參數（如 `run-suite = (setup test-cb, test-cb) {}` 中的無名第二參數）— 本次僅支援 `name type` 形式的常規參數；無名參數僅在函式型別內部（`parseFunctionTypeEntry`）支援

## Impact
- Affected specs: `support-fn-type-params`（其實作的匿名函式型別語法受開關管制）
- Affected code:
  - `src/build/pkg.go` — `Package` 新增 `Compiler` 欄位、新增 `CompilerOptions` 結構體
  - `src/build/builder.go` — `BuildFile`/`VetFile` 讀取開關並傳給 parser
  - `src/parser/parser.go` — `Parser` 新增 `AllowAnonymousFnType` 欄位；`parseParamTypeAfterName` 受開關控制；新增具名函式型別定義解析；`parseStatement`/`looksLikeTypeAlias` 調整
  - `src/parser/ast.go` — `TypeAlias` 的 `Type` 欄位可為 `*FunctionType`（已有支援，無需修改結構體）
  - `src/build/llvm/stmt.go` — 參數型別為 `NamedType` 時查 `fnTypeAliases` 解析為 `FunctionType`
  - `src/build/transpiler.go` — 新增 `fnTypeAliases` map；型別解析時考慮函式型別別名
  - `example/test1/package.jsonc` — 新增 `"anonymous-fn-type": false`
  - `tests/fn-type-params.no` — 需配合開關或改用具名形式
  - `tests/fn-type-return.no` — 同上

## ADDED Requirements

### Requirement: 編譯器開關 anonymous-fn-type
系統 SHALL 在 package.jsonc 的 `compiler` 區塊支援 `anonymous-fn-type` 布林欄位，預設 `false`。

#### Scenario: 預設關閉
- **WHEN** package.jsonc 的 `compiler` 區塊未指定 `anonymous-fn-type`
- **THEN** 編譯器視為 `false`，匿名函式型別參數（如 `cb ()()`）在參數列表中被拒絕

#### Scenario: 明確開啟
- **WHEN** package.jsonc 含 `"compiler": { "anonymous-fn-type": true }`
- **THEN** 編譯器允許匿名函式型別參數（如 `cb ()()`、`cb ()(i64)`）

### Requirement: 具名函式型別定義
系統 SHALL 支援以 `name = (params)(results)?` 語法在頂層定義具名函式型別別名。

#### Scenario: 無參無返回
- **WHEN** 使用者宣告 `test-cb = ()`
- **THEN** parser 將其解析為 `TypeAlias{ Name: "test-cb", Type: FunctionType{ Params: [], Results: [] } }`

#### Scenario: 帶參帶返回
- **WHEN** 使用者宣告 `compute = (n i64)(r i64)`
- **THEN** parser 將其解析為 `TypeAlias{ Name: "compute", Type: FunctionType{ Params: [{Name:"n", Type:i64}], Results: [{Name:"r", Type:i64}] } }`

#### Scenario: 與函式定義區分
- **WHEN** 使用者宣告 `foo = () { print('hi') }`（有 body）
- **THEN** parser 將其解析為函式定義（FunctionDefinition），非型別別名
- **AND** `foo = ()`（無 body）解析為型別別名

### Requirement: 具名函式型別作為參數型別
系統 SHALL 允許在函式參數列表中使用具名函式型別作為參數型別，無論 `anonymous-fn-type` 開關狀態。

#### Scenario: 使用具名函式型別
- **GIVEN** 已定義 `test-cb = ()`
- **WHEN** 使用者宣告 `run-suite = (setup test-cb, teardown test-cb) {}`
- **THEN** parser 將 `setup` 和 `teardown` 的型別解析為 `NamedType{ Value: "test-cb" }`
- **AND** codegen 將 `test-cb` 解析為對應的 `FunctionType`，為 `setup`/`teardown` 配置函式指標並註冊間接呼叫

#### Scenario: 開關關閉時仍可使用具名形式
- **GIVEN** `anonymous-fn-type = false` 且已定義 `test-cb = ()`
- **WHEN** 使用者宣告 `run-suite = (setup test-cb, teardown test-cb) { setup(); teardown() }`
- **THEN** 編譯成功，`setup()` 和 `teardown()` 產生間接呼叫

### Requirement: 開關關閉時拒絕匿名函式型別參數
系統 SHALL 在 `anonymous-fn-type = false` 時，拒絕參數列表中的匿名函式型別語法。

#### Scenario: 開關關閉時使用匿名形式
- **GIVEN** `anonymous-fn-type = false`
- **WHEN** 使用者宣告 `test-run = (name str, cb ()()) { cb() }`
- **THEN** parser 報錯，提示需使用具名函式型別或啟用 `anonymous-fn-type`

## MODIFIED Requirements

### Requirement: parseParamTypeAfterName 的 LPAREN 分支
原：當 `p.currentToken.Type == lexer.LPAREN` 時，呼叫 `parseFunctionType()` 解析匿名函式型別。
改：僅在 `p.AllowAnonymousFnType == true` 時觸發 LPAREN 分支；否則回傳 false（觸發「expected parameter type」錯誤）。

### Requirement: Package 結構體
原：`Package` 結構體無 `Compiler` 欄位，package.jsonc 的 `compiler` 區塊被忽略。
改：`Package` 新增 `Compiler CompilerOptions` 欄位，其中 `CompilerOptions` 含 `AnonymousFnType bool`。

## REMOVED Requirements

### Requirement: 無條件支援匿名函式型別參數
**Reason**: 改為由編譯器開關控制，預設關閉。
**Migration**: 在 package.jsonc 中設定 `"anonymous-fn-type": true` 以恢復原有行為，或改用具名函式型別定義。
