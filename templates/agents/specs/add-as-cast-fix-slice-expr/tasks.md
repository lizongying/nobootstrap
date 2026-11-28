# Tasks

實作順序：Bug 1（`as` 型別轉型）已完成；Bug 2（`generateSliceExpression` 接收者）待實作；最後驗證。

## 階段一：`as` 型別轉型語法支援（已完成）

- [x] Task 1: 新增 `CastExpression` AST 節點
  - 修改 `src/parser/ast.go`
  - 新增 `CastExpression` struct（`Token`、`Expr`、`Type` 欄位）
  - 實作 `expressionNode()`、`Pos()`、`EndPos()`、`String()`
  - 驗證：`go build ./...` 通過

- [x] Task 2: Parser 支援 `as` 中綴運算
  - 修改 `src/parser/parser.go`
  - 在 `precedences` map 新增 `lexer.AS: CONDITIONAL`
  - 將 prefix 階段的 `case lexer.AS:` 改為錯誤處理
  - 在中綴運算迴圈新增 `AS` 處理：`parseTypeExpression()` 解析型別後構造 `CastExpression`
  - 驗證：`go build ./...` 通過

- [x] Task 3: Codegen 支援 CastExpression
  - 修改 `src/build/llvm/expr.go`
  - 在 `generateExprWithSB` type switch 新增 `*parser.CastExpression` case
  - 新增 `generateCastExpression` 函式（簡化實作：回傳 `e.Expr` 的 codegen 結果）
  - 驗證：`make no` 通過

## 階段二：`generateSliceExpression` 接收者修正（待實作）

- [ ] Task 4: 修正 `generateSliceExpression` 支援非 Identifier 接收者
  - 修改 `src/build/llvm/expr.go` 的 `generateSliceExpression`（line 3012+）
  - 早期計算 `recvPtr`（接收者指標）與 `recvType`（接收者 LLVM 型別）：
    - 若 `expr.Left` 為 `*parser.Identifier`：`recvPtr = g.varAddr(varName)`，`recvType` 由 `g.varTypes[varName]` 取得（向後相容）
    - 否則：`recvType = g.exprResultLLVMType(expr.Left)`，`recvPtr = g.generateExprPtr(sb, expr.Left)`
  - 依 `recvType` 設定 `isVec`/`isArr`/`isStr`/`isStrShort`
  - 若 `!isVec && !isArr && !isStr && !isStrShort` 仍回傳 `"0"`（保留防呆）
  - 將所有 `g.varAddr(varName)` 呼叫改為使用 `recvPtr`
  - 將 `g.arrayElemTypes[varName]` 查詢保留（對 Identifier 仍可用）；非 Identifier 時以預設 `elemSize` 或由 `recvType` 推導
  - 驗證：`make no` 通過

## 階段三：驗證

- [ ] Task 5: map 功能建置驗證
  - 執行 `./bin/no build tests/map.no`
  - 預期：建置成功
  - 若因 argon2.no 的 `%vec + i64` 算術錯誤或 cookie.no option match 缺 `err` 分支錯誤失敗，記錄為已知外部問題（與本 spec 無關）

- [ ] Task 6: map 功能執行驗證
  - 執行 `./bin/no run tests/map.no`
  - 預期輸出兩行：`0` 與 `2`
  - 若因上述已知外部問題無法執行，記錄之

- [ ] Task 7: 回歸測試
  - 執行 `go test ./parser/ ./fmt/ ./build/`
  - 預期：全部通過，無回歸

- [ ] Task 8: 除錯 print 陳述式清除
  - 確認 `src/build/llvm/expr.go`、`src/parser/parser.go`、`src/parser/ast.go` 中無除錯用 print 陳述式
  - 驗證：`go build ./...` 通過

# Task Dependencies

- Task 1, 2, 3 已完成
- Task 4 為本次實作重點，獨立於 Task 1-3（但同檔案）
- Task 5, 6 依賴 Task 4
- Task 7 依賴 Task 4
- Task 8 與 Task 4 同步進行
