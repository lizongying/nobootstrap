# Checklist

## Bug 1：`as` 型別轉型語法（已完成）

### AST 節點
- [x] `src/parser/ast.go` 含 `CastExpression` struct
- [x] `CastExpression` 含 `Token`、`Expr`、`Type` 欄位
- [x] 實作 `expressionNode()`、`Pos()`、`EndPos()`、`String()`

### Parser
- [x] `precedences` map 含 `lexer.AS: CONDITIONAL`
- [x] prefix 階段的 `case lexer.AS:` 為錯誤處理（不再建 `Identifier("as")`）
- [x] 中綴運算迴圈含 `AS` 處理：`parseTypeExpression()` 解析型別後構造 `CastExpression`
- [x] `go build ./...` 通過

### Codegen
- [x] `generateExprWithSB` type switch 含 `*parser.CastExpression` case
- [x] `generateCastExpression` 函式存在且回傳 `e.Expr` 的 codegen 結果
- [x] `make no` 通過

## Bug 2：`generateSliceExpression` 接收者修正

### 接收者型別推導
- [ ] `generateSliceExpression` 對非 Identifier 接收者使用 `exprResultLLVMType(expr.Left)` 取得型別
- [ ] `generateSliceExpression` 對非 Identifier 接收者使用 `generateExprPtr(sb, expr.Left)` 取得指標
- [ ] Identifier 接收者仍走 `varAddr` 路徑（向後相容）

### 型別判定
- [ ] `isVec`/`isArr`/`isStr`/`isStrShort` 對非 Identifier 接收者正確設定
- [ ] 非法接收者型別仍回傳 `"0"`（保留防呆）

### 指標使用
- [ ] 所有 `g.varAddr(varName)` 呼叫改為使用 `recvPtr`
- [ ] `g.arrayElemTypes[varName]` 查詢對非 Identifier 接收者有 fallback（預設 elemSize 或由 recvType 推導）

### 建置驗證
- [ ] `make no` 通過
- [ ] `./bin/no build tests/map.no` 通過（或僅因 argon2.no/cookie.no 外部問題失敗）
- [ ] LLVM IR 中不再出現 `call void @()`
- [ ] LLVM IR 中不再出現 `%vec* 0`
- [ ] `./bin/no run tests/map.no` 輸出 `0` 與 `2`（或因外部問題無法執行）

## 回歸驗證
- [ ] `go test ./parser/` 通過
- [ ] `go test ./fmt/` 通過
- [ ] `go test ./build/` 通過

## 範圍控制
- [ ] 未修改 map 功能程式碼（`src/std/map/map.no`、parser 的 MapType 相關邏輯、`types.go` hashmap、`stmt.go` MapType codegen）
- [ ] 未修改 `fix-slice-method-resolution` spec 範圍內的程式碼（`generateCallExpression` 方法解析、`varLLVMType`、`getStrPtr`、`exprResultLLVMType` SliceExpression case）
- [ ] 未 rollback `src/std/hash/` 下的密碼學檔案
- [ ] 未建立 spec 檔案以外的文件
- [ ] 除錯用的 print 陳述式已移除
