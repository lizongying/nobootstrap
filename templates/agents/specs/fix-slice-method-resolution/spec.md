# 修正 SliceExpression 接收者與方法解析 Spec

## Why

Nolang 編譯器在 `./bin/no build tests/map.no` 時於生成的 LLVM IR 第 82691 行產生 `call void @()`（空函式名），導致建置失敗。根本原因是 codegen 的方法解析路徑僅處理 `Identifier` 接收者，當接收者為 `DotExpression`、`SliceExpression`、`CallExpression` 或 `IndexExpression` 時，無法推導出正確的接收者型別，進而無法解析方法名稱。

此問題阻擋了 `add-map-keyword` spec 的驗證（map.no 建置失敗），同時也影響 std/net 模組中既有的合法程式碼（如 `cookie.no` 中 `c.value = first-pair.slice(eq-pos + 1, first-pair.len)` 與 `c.value = c.value.trim()`、`http3.no` 中 `buf[pos..pos + name-len].to-str()`、`tls.no` 中 `.client-mac-key[..]` 等）。

此外，相關的型別推導路徑（`exprResultLLVMType`、`varLLVMType`、`getStrPtr`）亦有相同缺陷，需一併修正以避免連鎖型別錯誤（如 `ma-s` 被推導為 `i64` 而非 `%str-long`、`%arr.idx.val` 型別不符等）。

## What Changes

- **`exprResultLLVMType`**（`src/build/llvm/expr.go`）：新增 `*parser.SliceExpression` case，依左運算元型別回傳 `%str-long`（當 receiver 為 str-long/str-short）或 `%vec`（當 receiver 為 vec/arr）。
- **`getStrPtr`**（`src/build/llvm/expr.go`）：
  - 新增 `IndexExpression` 路徑，透過 `generateExprPtr` 取得指標，避免回傳 value 導致 `%arr.idx.val` 型別為 `%str-long` 但預期 `ptr` 的錯誤。
  - 新增 `%str-short` alloca 路徑，補完對 short 字串的指標化支援。
- **`generateCallExpression` 方法解析**（`src/build/llvm/call.go`）：在既有 `IndexExpression` 接收者分支之後，新增三個 `else if` 分支處理：
  - `DotExpression` 接收者
  - `SliceExpression` 接收者
  - `CallExpression` 接收者
  
  每個分支以 `exprResultLLVMType(receiverExpr)` 推導接收者 LLVM 型別，剝去 `%` 前綴後組成候選名單（包含 `str-short`/`str-long` → `str` 別名，以及 `llvmTypeToNolang` 中的基本型別別名），依序查詢 `funcRetTypes` 與 `builtin.FindBuiltinMethod`，命中即設置 `fnName` 與 `methodReceiver`。
- **`varLLVMType`**（`src/build/llvm/stmt.go`）：在 DotExpression 賦值路徑中新增 `switch recvExpr.(type)` 區塊，涵蓋 `DotExpression`/`IndexExpression`/`SliceExpression`/`CallExpression` 接收者，使用與 call.go 相同的候選名單策略解析方法回傳型別，避免 `ma-s = c.max-age.to-str()` 被誤推為 `i64`。

### 不在本次範圍
- `chacha20-poly1305.no` 使用 `as` 型別轉型語法（parser 不支援）的問題（該檔為本次 session 中意外產生，與本 spec 無關，建議另行處理）
- map 功能本身的實作（屬 `add-map-keyword` spec 範圍）
- `as` 型別轉型語法的 parser 支援（如有需要應另立 spec）

## Impact

- **Affected specs**：
  - `add-map-keyword`（本修正解除其建置阻擋）
  - `std-net`（cookie.no、http3.no、tls.no 中既有合法程式碼受惠）
- **Affected code**：
  - `src/build/llvm/expr.go`（`exprResultLLVMType` 新增 SliceExpression case；`getStrPtr` 新增 IndexExpression 與 %str-short 路徑）
  - `src/build/llvm/call.go`（`generateCallExpression` 新增 DotExpression/SliceExpression/CallExpression 接收者分支）
  - `src/build/llvm/stmt.go`（`varLLVMType` 新增非 Identifier 接收者的型別推導 switch）

## ADDED Requirements

### Requirement: SliceExpression 型別推導
`exprResultLLVMType` SHALL 支援 `*parser.SliceExpression` 節點，依左運算元型別回傳正確的 LLVM 型別。

#### Scenario: str-long 切片
- **WHEN** receiver 為 `%str-long` 或 `%str-short` 型別的運算式
- **THEN** `exprResultLLVMType` 回傳 `%str-long`

#### Scenario: vec/arr 切片
- **WHEN** receiver 為 `%vec` 或 `%arr` 型別的運算式
- **THEN** `exprResultLLVMType` 回傳 `%vec`

### Requirement: IndexExpression 指標化
`getStrPtr` SHALL 對 `*parser.IndexExpression` 透過 `generateExprPtr` 取得指標，避免回傳 value 導致型別不符。

#### Scenario: 陣列索引字串
- **WHEN** 運算式為 `names[i]`（names 為 str 陣列）
- **THEN** `getStrPtr` 透過 `generateExprPtr` 回傳指標，而非直接回傳 value

### Requirement: 非 Identifier 接收者的方法解析
`generateCallExpression` SHALL 對 `DotExpression`、`SliceExpression`、`CallExpression` 接收者推導接收者型別並解析方法名稱。

#### Scenario: DotExpression 接收者方法呼叫
- **WHEN** 程式碼為 `c.value.trim()`（c.value 為 DotExpression）
- **THEN** 編譯器推導 receiver 型別為 `%str-long`，候選名單含 `str-long`、`str`，解析至 `str.trim` 並生成正確呼叫

#### Scenario: SliceExpression 接收者方法呼叫
- **WHEN** 程式碼為 `first-pair.slice(...)` 或 `buf[pos..pos+n].to-str()`
- **THEN** 編譯器推導 receiver 型別為 `%str-long` 或 `%vec`，並解析至對應方法

#### Scenario: CallExpression 接收者方法呼叫
- **WHEN** 程式碼為 `f().method()`
- **THEN** 編譯器推導 receiver 型別為 f() 的回傳型別，並解析至對應方法

#### Scenario: 不再產生空函式名
- **WHEN** 上述任一情境發生
- **THEN** 生成的 LLVM IR 不再出現 `call void @()`（空函式名）

### Requirement: varLLVMType 對非 Identifier 接收者的型別推導
`varLLVMType` SHALL 對 `DotExpression`/`IndexExpression`/`SliceExpression`/`CallExpression` 接收者使用與 call.go 一致的候選名單策略推導方法回傳型別。

#### Scenario: to-str 結果變數型別
- **WHEN** 程式碼為 `ma-s = c.max-age.to-str()`
- **THEN** `varLLVMType` 將 `ma-s` 推導為 `%str-long`，而非 `i64`

## MODIFIED Requirements

### Requirement: generateCallExpression 方法解析
原：方法解析僅處理 `Identifier` 與 `IndexExpression` 接收者，其他接收者產生 `call void @()`。
改：新增 `DotExpression`、`SliceExpression`、`CallExpression` 接收者分支，以 `exprResultLLVMType` 推導型別並查詢 `funcRetTypes`/`builtin.FindBuiltinMethod`。

### Requirement: varLLVMType
原：DotExpression 賦值路徑僅處理 `Identifier` 接收者。
改：新增 `switch recvExpr.(type)` 涵蓋 `DotExpression`/`IndexExpression`/`SliceExpression`/`CallExpression`。

### Requirement: getStrPtr
原：僅處理 `Identifier` 與 `%str-long` alloca。
改：新增 `IndexExpression` 透過 `generateExprPtr` 取指標路徑，與 `%str-short` alloca 路徑。

## REMOVED Requirements

### Requirement: generateSliceExpression 僅支援 Identifier 接收者
**Reason**：此限制導致 DotExpression/SliceExpression/CallExpression 接收者的切片運算無法編譯。
**Migration**：呼叫端改為先將中間結果存入臨時變數後再切片的寫法不再必要；可直接鏈式呼叫。
