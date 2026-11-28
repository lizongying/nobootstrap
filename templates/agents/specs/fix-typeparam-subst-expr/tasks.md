# Tasks

- [ ] Task 1: 在 `substituteExpr` 新增 `*parser.IfExpression` case
  - [ ] SubTask 1.1: 在 `src/build/transpiler.go` 的 `substituteExpr` switch 中，於 `*parser.GroupedExpression` case 之前新增 `*parser.IfExpression` case
  - [ ] SubTask 1.2: 對 `e.Condition` 呼叫 `substituteExpr(e.Condition, subst)`
  - [ ] SubTask 1.3: 對 `e.Consequence` 與 `e.Alternative` 呼叫 `substituteBody(...)`（若非 nil）
  - [ ] SubTask 1.4: 對 `e.MatchedExpr` 呼叫 `substituteExpr(...)`（若非 nil）
  - [ ] SubTask 1.5: 對 `e.DotValBody` 呼叫 `substituteBody(...)`（若非 nil）
  - [ ] SubTask 1.6: 保留 `Token`、`IsBareMatch`、`IsStandalone`、`OpeningBraceComment` 等欄位原值

- [ ] Task 2: 在 `substituteExpr` 新增 `*parser.AssignExpression` case
  - [ ] SubTask 2.1: 新增 `*parser.AssignExpression` case
  - [ ] SubTask 2.2: 回傳新的 `AssignExpression`，`Left` 為 `substituteExpr(e.Left, subst)`，`Value` 為 `substituteExpr(e.Value, subst)`，`Token` 保留原值

- [ ] Task 3: 在 `substituteExpr` 新增 `*parser.DotExpression` case（防禦性補全）
  - [ ] SubTask 3.1: 查看 `src/parser/ast.go` 中 `DotExpression` 結構定義，確認欄位名稱（Left、Index/Right 等）
  - [ ] SubTask 3.2: 新增 `*parser.DotExpression` case，對所有 Expression 類型子欄位呼叫 `substituteExpr`

- [ ] Task 4: 在 `substituteExpr` 新增 `*parser.SliceExpression` case（防禦性補全）
  - [ ] SubTask 4.1: 新增 `*parser.SliceExpression` case
  - [ ] SubTask 4.2: 對 `e.Left` 呼叫 `substituteExpr(e.Left, subst)`，對 `e.Range` 呼叫 `substituteRange(e.Range, subst)`

- [ ] Task 5: 在 `substituteExpr` 新增 `*parser.ConditionalExpression` case（防禦性補全）
  - [ ] SubTask 5.1: 新增 `*parser.ConditionalExpression` case
  - [ ] SubTask 5.2: 對 `e.Condition`、`e.Consequence`、`e.Alternative` 呼叫 `substituteExpr`

- [ ] Task 6: 驗證最小重現案例
  - [ ] SubTask 6.1: 執行 `make no` 重建二進位
  - [ ] SubTask 6.2: 執行 `./bin/no run tests/str-at-minimal.no`（內容為 `print(42)`），確認輸出 `42` 且無 `%n` 錯誤

- [ ] Task 7: 驗證 arr 方法測試
  - [ ] SubTask 7.1: 執行 `./bin/no vet tests/arr-test.no` 無錯誤
  - [ ] SubTask 7.2: 執行 `./bin/no run tests/arr-test.no`，確認所有 16 個測試函數依序輸出正確結果
  - [ ] SubTask 7.3: 特別驗證 `test-arr-at`（含 match 塊 `i < 0 -> val = nil`）、`test-arr-to-str`（含 match 塊 `n == 0 -> out = '[]'`）通過

- [ ] Task 8: 驗證標準庫無回歸
  - [ ] SubTask 8.1: 執行 `./bin/no vet ./src/std` 無錯誤
  - [ ] SubTask 8.2: 執行 `go test -count=1 ./build/... ./parser/...` 確認既有 Go 單元測試無回歸

- [ ] Task 9: 驗證 str 方法測試（解除 improve-str-arr-vec-methods Task 26 阻塞）
  - [ ] SubTask 9.1: 執行 `./bin/no run tests/str-test.no`，確認新增 str 方法（含 `[n]t.to-str` 觸發路徑）通過

# Task Dependencies
- Task 1-5 相互獨立，可並行實作（但建議順序提交以便 review）
- Task 6 依賴 Task 1-5 完成
- Task 7、Task 8、Task 9 依賴 Task 6 通過
- Task 7、Task 8、Task 9 可並行驗證
