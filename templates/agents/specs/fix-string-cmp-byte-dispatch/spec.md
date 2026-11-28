# 修正 generateStringCmp 對位元組比較誤用 Spec

## Why

編譯 `tests/map.no` 時，`s[i] == '='`（位元組值 vs 單字元字串字面量）錯誤分派至
`generateStringCmp`，後者使用 `getStrPtr` + `strcmp`，將 i64 位元組值當作 `%str-long*`
指標使用，導致 LLVM 型別不匹配錯誤：
`'%str-longidx.zext.N defined with type i64 but expected ptr'`。

同類問題也出現在位元組算術（`c - '2' + 26` 被誤判為字串相接），以及 `val = c - 'A'`
的變數型別推論（被誤推為 `%str-long` 而非 `i64`）。

## What Changes

- 在 `src/build/llvm/expr.go` 新增輔助函式：
  - `isByteValueExpr(expr)` — 判斷運算式是否產生位元組值（str 索引回傳值或 i8 變數）
  - `isSingleCharStringLit(expr)` — 判斷運算式是否為單字元字串字面量
  - `generateByteCmp(sb, expr)` — 對兩個 i64 值產生 `icmp`（StringLiteral 側以
    `coerceStrLitToByte` 取出位元組）
  - `generateByteCmpI1(sb, expr)` — 同上但回傳 i1（不 zext i64）
  - `generateByteArith(sb, expr)` — 對 `+`/`-` 產生位元組算術（i64）
- 更新 `isStringExpr` 對巢狀 InfixExpression 的處理：單字元 StringLiteral 配非字串
  運算元時回傳 false（避免被當作字串相接）
- 在 `generateInfix` 與 `generateInfixI1` 的 `isStringExpr` 區塊**之前**加入位元組比較
  與位元組算術分派（使用 `isSingleCharStringLit` + `!isStringExpr` 條件）
- **修正 `varLLVMType`（stmt.go:568）型別推論**：當 InfixExpression 為位元組算術
  （單字元 StringLiteral 配非字串運算元）時，應回傳 `i64` 而非 `%str-long`

### BREAKING

無。僅修正錯誤分派路徑，既有字串比較與字串相接行為不變。

## Impact

- **Affected specs**：`add-map-keyword`（map.no 需本修正才能通過編譯）
- **Affected code**：
  - `src/build/llvm/expr.go`（輔助函式、`isStringExpr`、`generateInfix`、`generateInfixI1`）
  - `src/build/llvm/stmt.go`（`varLLVMType` 型別推論修正）

## ADDED Requirements

### Requirement: Byte Comparison Dispatch
系統 SHALL 對「單字元字串字面量 vs 非字串運算元」的比較運算式（如 `s[i] == '='`、
`c >= 'A'`）分派至整數 `icmp` 而非字串 `strcmp`。

#### Scenario: 字串索引值與單字元字面量比較
- **WHEN** 使用者寫 `s[i] == '='`（s 為 str）
- **THEN** 編譯為 `icmp eq i64 %s.idx.zext, <byte of '='>`

#### Scenario: 位元組變數與單字元字面量比較
- **WHEN** 使用者寫 `c >= 'A' && c <= 'Z'`（c 為 i64）
- **THEN** 編譯為兩個 `icmp` 指令鏈

### Requirement: Byte Arithmetic Dispatch
系統 SHALL 對「單字元字串字面量 vs 非字串運算元」的 `+`/`-` 運算式（如 `c - 'A'`、
`c - '2' + 26`）分派至整數算術而非字串相接。

#### Scenario: 位元組減法
- **WHEN** 使用者寫 `c - 'A'`（c 為 i64）
- **THEN** 編譯為 `sub i64 %c, <byte of 'A'>`

#### Scenario: 混合位元組算術
- **WHEN** 使用者寫 `c - '2' + 26`
- **THEN** 編譯為整數 `sub` + `add`

### Requirement: Byte Arithmetic Type Inference
`varLLVMType` SHALL 對位元組算術運算式（單字元 StringLiteral 配非字串運算元）推導
為 `i64`，而非 `%str-long`。

#### Scenario: 從位元組算術推導變數型別
- **WHEN** 使用者寫 `val = c - 'A'`（c 為 i64）
- **THEN** `val` 的 LLVM 型別為 `i64`，產生 `store i64 %bytarith.sub.N, i64* %val`

## MODIFIED Requirements

### Requirement: isStringExpr
`isStringExpr` 對巢狀 InfixExpression：當運算子為 `-`/`+`/`*` 且一側為單字元
StringLiteral、另一側非字串運算式時，回傳 false（標示為位元組算術而非字串運算）。

### Requirement: varLLVMType
`varLLVMType` 對 InfixExpression：在檢查字串相接（`isStringExpr`）之前，先檢查是否為
位元組算術（`isSingleCharStringLit` 配 `!isStringExpr`），若是則落入整數型別推導路徑
（`intExprLLVMType`），回傳 `i64`。

## REMOVED Requirements

無。
