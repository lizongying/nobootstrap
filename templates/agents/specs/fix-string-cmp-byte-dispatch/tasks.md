# Tasks

本修正分為三個階段：輔助函式與分派（前次 session 已完成）→ 型別推論修正（本次重點）
→ 驗證。

## 階段一：輔助函式與分派（已完成）

- [x] Task 1: 新增 `isSingleCharStringLit` 輔助函式
  - 於 `src/build/llvm/expr.go` 新增
  - 判斷運算式是否為 `*parser.StringLiteral` 且 `len(Value) == 1`
- [x] Task 2: 新增 `isByteValueExpr` 輔助函式
  - 於 `src/build/llvm/expr.go` 新增
  - 判斷 IndexExpression 左值為 str 變數，或 Identifier 型別為 i8
- [x] Task 3: 新增 `generateByteCmp` 函式
  - 產生 `icmp` 指令比較兩個 i64 值
  - StringLiteral 側以 `coerceStrLitToByte` 取出首位元組
  - 回傳 zext i64 結果
- [x] Task 4: 新增 `generateByteCmpI1` 函式
  - 同 Task 3 但回傳 i1（不 zext）
- [x] Task 5: 新增 `generateByteArith` 函式
  - 對 `+` 產生 `add i64`、對 `-` 產生 `sub i64`
  - StringLiteral 側以 `coerceStrLitToByte` 取出位元組
- [x] Task 6: 更新 `isStringExpr` 處理巢狀 InfixExpression
  - 運算子為 `-`/`+`/`*` 時：單字元 StringLiteral 配非字串運算元回傳 false
- [x] Task 7: 在 `generateInfix` 加入位元組比較與算術分派
  - 在 `isStringExpr` 區塊之前檢查 `isSingleCharStringLit` + `!isStringExpr`
  - 比較運算子分派至 `generateByteCmp`，`+`/`-` 分派至 `generateByteArith`
- [x] Task 8: 在 `generateInfixI1` 加入位元組比較分派
  - 同 Task 7 但分派至 `generateByteCmpI1`

## 階段二：型別推論修正（本次重點）

- [x] Task 9: 修正 `varLLVMType` 對位元組算術的型別推論
  - 檔案：`src/build/llvm/stmt.go` line 568
  - 在 `isStringExpr` 檢查之前加入位元組算術檢查
  - 條件：`isSingleCharStringLit(v.Left) && !g.isStringExpr(v.Right)` 或反向
  - 若為位元組算術則落入 `intExprLLVMType` 路徑（回傳 `i64`）
  - 驗證：`./bin/no build tests/map.no` 不再出現
    `'%bytarith.sub.N defined with type i64 but expected %str-long'`（IR line 26535 現為 `store i64 %bytarith.sub.15457, i64* %val`）

## 階段三：驗證

- [x] Task 10: 執行 `make no` 並確認成功
- [x] Task 11: 執行 `./bin/no build tests/map.no` — byte-cmp 錯誤已消除；揭露預存 blake2b 全域常數 bug（非本次變更所致）
- [x] Task 12: 執行 `./bin/no run tests/map.no` — 被 blake2b 預存問題阻擋（非本次變更所致）
- [x] Task 13: 執行 `go test ./build/` — 通過（ok 1.667s）
- [x] Task 14: 執行 `go test ./parser/ ./fmt/` — `./fmt/` 通過；`./parser/` TestParseMapType 為預存失敗（stash stmt.go 後仍失敗，來自 add-map-keyword 工作）

# Task Dependencies

- Task 9 依賴 Task 1-8（輔助函式與分派已就位）
- Task 10-14 依賴 Task 9
