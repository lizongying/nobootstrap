# `as` 型別轉型與 SliceExpression 接收者修正 Spec

## Why

Nolang 編譯器在 `./bin/no build tests/map.no` 時失敗，原因有二：

1. **`as` 型別轉型語法未支援**：`src/std/hash/` 下的密碼學模組（chacha20-poly1305.no、aes-256.no 等）共 48 處使用 `expr as u64` 語法，但 lexer 雖有 `AS` 關鍵字，parser 卻將 `as` 誤建為 `Identifier("as")`，導致 `expected right parenthesis, got AS instead` 錯誤。
2. **`generateSliceExpression` 只支援 Identifier 接收者**：當切片運算的左運算元為 `DotExpression`（如 `tls.no` 中 `.client-mac-key[..]`、`argon2.no` 中 `hmac-sha256(.client-mac-key[..], mac-input)`）時，`varName` 為空字串，所有型別檢查失敗，函式回傳 `"0"`，導致 `call void @()` 與 `%vec* 0` 等錯誤。

兩者共同阻擋了 `tests/map.no` 的建置（map.no 間接依賴 std/hash 模組）。

## What Changes

### Bug 1：`as` 型別轉型語法支援（已實作）

- **`src/parser/ast.go`**：新增 `CastExpression` AST 節點（`Token`、`Expr`、`Type` 欄位），實作 `expressionNode()`、`Pos()`、`EndPos()`、`String()`。
- **`src/parser/parser.go`**：
  - 在 `precedences` map 新增 `lexer.AS: CONDITIONAL`（優先級低於算術、高於賦值）。
  - 將 `parseExpression` 中原本誤建 `Identifier("as")` 的 `case lexer.AS:` 改為錯誤處理（`as` 不該出現在表達式開頭）。
  - 在中綴運算迴圈中新增 `AS` 處理：消耗 `as` token 後以 `parseTypeExpression()` 解析目標型別，構造 `CastExpression`。
- **`src/build/llvm/expr.go`**：
  - 在 `generateExprWithSB` 的 type switch 新增 `*parser.CastExpression` case。
  - 新增 `generateCastExpression` 函式：簡化實作（直接回傳 `e.Expr` 的 codegen 結果），因所有 Nolang 整數在 LLVM 中皆以 i64 儲存，整數對整數轉型為 no-op。

### Bug 2：`generateSliceExpression` 支援非 Identifier 接收者（待實作）

- **`src/build/llvm/expr.go`** 的 `generateSliceExpression`（line 3012+）：
  - 為非 Identifier 接收者計算 `recvPtr`（指標）與 `recvType`（LLVM 型別字串）。
  - 使用 `exprResultLLVMType(expr.Left)` 取得接收者型別，判定 `isVec`/`isArr`/`isStr`/`isStrShort`。
  - 使用 `generateExprPtr(sb, expr.Left)` 取得非 Identifier 接收者的指標。
  - 將所有 `g.varAddr(varName)` 呼叫改為使用 `recvPtr`（Identifier 時仍走 `varAddr`，非 Identifier 時走 `generateExprPtr`）。
  - 將 `g.arrayElemTypes[varName]` 查詢改為透過接收者型別推導元素型別（對 `%vec`/`%arr` 結構型別可由 `arrayElemTypes` 查 varName，或對 DotExpression 由欄位型別推導）。

### 不在本次範圍

- map 功能本身的實作（屬 `add-map-keyword` spec 範圍）
- `generateCallExpression` 的方法解析修正（屬 `fix-slice-method-resolution` spec 範圍）
- `varLLVMType` 對非 Identifier 接收者的型別推導（屬 `fix-slice-method-resolution` spec 範圍）
- `exprResultLLVMType` 新增 SliceExpression case（屬 `fix-slice-method-resolution` spec 範圍）
- 既存的 argon2.no `%vec + i64` 算術錯誤與 cookie.no option match 缺 `err` 分支錯誤（與本 spec 無關）

## Impact

- **Affected specs**：
  - `add-map-keyword`（本修正解除其建置阻擋）
  - `fix-slice-method-resolution`（互補關係：本 spec 修正 `generateSliceExpression` 本身，該 spec 修正方法解析路徑）
- **Affected code**：
  - `src/parser/ast.go`（新增 `CastExpression` 節點）
  - `src/parser/parser.go`（`AS` 優先級、中綴迴圈 `AS` 處理）
  - `src/build/llvm/expr.go`（`generateCastExpression`、`generateSliceExpression` 接收者型別推導）
- **Affected modules**：
  - `src/std/hash/`（chacha20-poly1305.no、aes-256.no 等 48 處 `as` 轉型受惠）
  - `src/std/net/tls.no`（`.client-mac-key[..]` 切片受惠）
  - `src/std/hash/argon2.no`（`.client-mac-key[..]` 切片受惠）

## ADDED Requirements

### Requirement: `as` 型別轉型語法

Parser SHALL 支援 `expr as Type` 語法，將其解析為 `CastExpression` AST 節點。

#### Scenario: 整數對整數轉型

- **WHEN** 程式碼為 `(r[4]*5) as u64`
- **THEN** parser 構造 `CastExpression{Expr: (r[4]*5), Type: u64}`，codegen 直接回傳 `e.Expr` 的結果（no-op）

#### Scenario: 多個 `as` 串聯

- **WHEN** 程式碼為 `a as u32 as u64`
- **THEN** parser 構造巢狀 `CastExpression{Expr: CastExpression{Expr: a, Type: u32}, Type: u64}`

#### Scenario: `as` 出現在表達式開頭

- **WHEN** 程式碼為 `as u64`
- **THEN** parser 回報錯誤 `unexpected 'as' at start of expression`

### Requirement: SliceExpression 支援非 Identifier 接收者

`generateSliceExpression` SHALL 對 `DotExpression`、`IndexExpression`、`SliceExpression`、`CallExpression` 等非 Identifier 接收者正確生成切片 LLVM IR。

#### Scenario: DotExpression 接收者切片

- **WHEN** 程式碼為 `.client-mac-key[..]`（`client-mac-key` 為 `[32]byte` 欄位）
- **THEN** `generateSliceExpression` 透過 `exprResultLLVMType` 推導接收者型別為 `%arr`，透過 `generateExprPtr` 取得欄位指標，生成正確的 GEP/load/store 指令

#### Scenario: 不再回傳 "0"

- **WHEN** 接收者為非 Identifier 表達式
- **THEN** `generateSliceExpression` 不再因 `varName == ""` 而回傳 `"0"`，不再產生 `call void @()` 或 `%vec* 0` 錯誤

## MODIFIED Requirements

### Requirement: parseExpression 中綴運算迴圈

原：`as` token 在 `parseExpression` 的 prefix 階段被誤建為 `Identifier("as")`。
改：`as` 在中綴運算迴圈中處理，優先級為 `CONDITIONAL`（低於算術、高於賦值），消耗 `as` 後解析目標型別並構造 `CastExpression`。

### Requirement: generateSliceExpression 接收者型別推導

原：僅透過 `expr.Left.(*parser.Identifier)` 取得 `varName`，再查 `g.varTypes[varName]` 判定型別；非 Identifier 接收者導致 `varName == ""` 而回傳 `"0"`。
改：先嘗試 Identifier 路徑（向後相容）；若非 Identifier，使用 `exprResultLLVMType(expr.Left)` 取得接收者 LLVM 型別，使用 `generateExprPtr(sb, expr.Left)` 取得指標，再據此生成 GEP/load 指令。

## REMOVED Requirements

### Requirement: generateSliceExpression 僅支援 Identifier 接收者

**Reason**：此限制導致 `tls.no`、`argon2.no` 等模組中 `.field[..]` 切片運算無法編譯，產生 `call void @()` 與 `%vec* 0` 錯誤。
**Migration**：呼叫端不再需要先將中間結果存入臨時變數再切片；可直接對 struct 欄位進行切片。
