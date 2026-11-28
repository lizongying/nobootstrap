# 修復泛型參數 n 在表達式中未替換 Spec

## Why

Nolang 編譯器的 `substituteExpr` 函數（`src/build/transpiler.go:2548`）在單態化 `[n]t` 方法時，
未處理 `IfExpression` 與 `AssignExpression` 兩種表達式節點。當 `[n]t` 方法體包含 match 塊
（反糖化為 IfExpression）或賦值表達式（AssignExpression）時，方法體內的泛型參數 `n`
（陣列長度）不會被替換為具體數值，導致 LLVM IR 中產生 `use of undefined value '%n'` 錯誤。

此為 pre-existing bug，阻塞所有 Nolang 程式的編譯（標準庫整體編譯，任何 `[n]t` 方法觸發即失敗），
具體表現為 `print(42)` 也無法編譯。直接阻塞 `improve-str-arr-vec-methods` spec 的 Task 24/26/27
（tests/arr-test.no、tests/str-test.no 的 runtime 驗證）。

## What Changes

- **`src/build/transpiler.go` — `substituteExpr` 函數新增表達式節點處理**：
  - 新增 `*parser.IfExpression` case：對 `Condition` 呼叫 `substituteExpr`，對 `Consequence`/`Alternative`/`DotValBody` 呼叫 `substituteBody`，對 `MatchedExpr` 呼叫 `substituteExpr`
  - 新增 `*parser.AssignExpression` case：對 `Left` 與 `Value` 呼叫 `substituteExpr`
  - 新增 `*parser.DotExpression` case：對 `Left`/`Index`/`Right`（若存在）呼叫 `substituteExpr`（防禦性補全，避免方法接收者中的 `n` 漏替換）
  - 新增 `*parser.SliceExpression` case：對 `Left` 呼叫 `substituteExpr`，對 `Range` 呼叫 `substituteRange`（防禦性補全）
  - 新增 `*parser.ConditionalExpression` case：對 `Condition`/`Consequence`/`Alternative` 呼叫 `substituteExpr`（防禦性補全，三元運算子）

## Impact

- **Affected specs**：
  - `improve-str-arr-vec-methods`（解除其 Task 24/26/27 的 runtime 驗證阻塞）
- **Affected code**：
  - `src/build/transpiler.go`（`substituteExpr` 函數新增 5 個 case）
- **不修改**：
  - `src/std/arr.no`、`src/std/vec.no`、`src/std/str.no` 等標準庫原始碼
  - `src/parser/ast.go` 中的 AST 節點定義
  - 任何測試檔案
- **驗證目標**：
  - `tests/str-at-minimal.no`（內容為 `print(42)`）可成功編譯並執行
  - `tests/arr-test.no` 可成功編譯並執行所有 16 個測試函數
  - `./bin/no vet ./src/std` 無錯誤
  - 既有 Go 單元測試（`go test ./build/...`）無回歸

## ADDED Requirements

### Requirement: substituteExpr 處理 IfExpression

`substituteExpr` SHALL 對 `*parser.IfExpression` 節點遞迴替換其所有子節點中的泛型參數，
確保 match 塊（`{ cond -> body; -> else }`，反糖化為 IfExpression）內的 `n` 被正確替換。

#### Scenario: match 塊中的 n 被替換
- **WHEN** `[n]t` 方法體包含 `{ n == 0 -> out = '[]'; -> { out = '[' } }` 且被單態化為 `[3]t`（subst = {n: "3"}）
- **THEN** `substituteExpr` 對 IfExpression 的 `Condition`（`n == 0`）替換為 `3 == 0`
- **AND** 對 `Consequence` 與 `Alternative` 區塊透過 `substituteBody` 遞迴替換其中所有語句
- **AND** 最終 LLVM IR 中不殘留 `%n` 未定義引用

#### Scenario: 巢狀 match 塊
- **WHEN** match 塊的 Consequence 內部又包含另一個 match 塊（IfExpression 內巢狀 IfExpression）
- **THEN** `substituteBody` 遞迴處理 Consequence 時，會再次呼叫 `substituteStmt` → `substituteExpr`，正確替換巢狀 IfExpression 中的 `n`

### Requirement: substituteExpr 處理 AssignExpression

`substituteExpr` SHALL 對 `*parser.AssignExpression` 節點遞迴替換其 `Left` 與 `Value` 子節點，
確保賦值表達式（如 `out = i64-to-str(.[n - 1])`）中的 `n` 被正確替換。

#### Scenario: 賦值表達式中的 n 被替換
- **WHEN** 方法體包含 `out = i64-to-str(.[n - 1])`（AssignExpression，Left 為 `out`，Value 為 CallExpression）且 subst = {n: "3"}
- **THEN** `substituteExpr` 對 `Value` 遞迴替換，將 `n - 1` 中的 `n` 替換為 `3`，得到 `i64-to-str(.[3 - 1])`
- **AND** 對 `Left`（`out`）遞迴替換（雖然通常不含泛型參數，但保持一致性）

### Requirement: substituteExpr 防禦性補全其他表達式節點

`substituteExpr` SHALL 對 `*parser.DotExpression`、`*parser.SliceExpression`、`*parser.ConditionalExpression`
節點遞迴替換其子節點，避免未來在方法接收者、切片運算、三元運算子中出現 `n` 時漏替換。

#### Scenario: DotExpression 接收者中的 n
- **WHEN** 方法體包含 `.[n - 1].method()`（DotExpression，Left 為 IndexExpression `.[n-1]`）且 subst = {n: "3"}
- **THEN** `substituteExpr` 對 `Left` 遞迴替換，將 `n - 1` 替換為 `3 - 1`

#### Scenario: SliceExpression 中的 n
- **WHEN** 方法體包含 `.[1..n]`（SliceExpression，Range.End 為 `n`）且 subst = {n: "3"}
- **THEN** `substituteExpr` 對 `Left` 呼叫 `substituteExpr`，對 `Range` 呼叫 `substituteRange`，將 `n` 替換為 `3`

#### Scenario: ConditionalExpression 中的 n
- **WHEN** 方法體包含三元運算子 `n > 0 ? x : y`（ConditionalExpression）且 subst = {n: "3"}
- **THEN** `substituteExpr` 對 `Condition`/`Consequence`/`Alternative` 遞迴替換，將 `n` 替換為 `3`

## MODIFIED Requirements

### Requirement: substituteExpr 表達式節點覆蓋範圍

原：`substituteExpr` 僅處理 `Identifier`、`IntegerLiteral`、`InfixExpression`、`PrefixExpression`、
`CallExpression`、`IndexExpression`、`GroupedExpression` 七種節點，其他表達式節點走 `default: return e`
直接返回不替換。

改：新增 `IfExpression`、`AssignExpression`、`DotExpression`、`SliceExpression`、`ConditionalExpression`
五個 case，對應遞迴替換其子節點。`default` 分支保持不變（用於未預期的節點類型，保持向後相容）。

## REMOVED Requirements

無（所有變更為既有函數的 case 補全，不移除任何功能）
