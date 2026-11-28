# Checklist

## Phase 1: substituteExpr 補全
- [ ] `substituteExpr` 新增 `*parser.IfExpression` case，對 Condition/Consequence/Alternative/MatchedExpr/DotValBody 遞迴替換
- [ ] `substituteExpr` 新增 `*parser.AssignExpression` case，對 Left/Value 遞迴替換
- [ ] `substituteExpr` 新增 `*parser.DotExpression` case，對子欄位遞迴替換
- [ ] `substituteExpr` 新增 `*parser.SliceExpression` case，對 Left/Range 遞迴替換
- [ ] `substituteExpr` 新增 `*parser.ConditionalExpression` case，對 Condition/Consequence/Alternative 遞迴替換

## Phase 2: 最小重現驗證
- [ ] `make no` 編譯成功
- [ ] `./bin/no run tests/str-at-minimal.no`（`print(42)`）輸出 `42` 且無 `%n` 錯誤

## Phase 3: arr 方法驗證
- [ ] `./bin/no vet tests/arr-test.no` 無錯誤
- [ ] `./bin/no run tests/arr-test.no` 全部 16 個測試函數通過
- [ ] `test-arr-at`（match 塊 `i < 0 -> val = nil; i >= n -> val = nil`）正確輸出
- [ ] `test-arr-to-str`（match 塊 `n == 0 -> out = '[]'`）正確輸出 `[1, 2, 3]`

## Phase 4: 標準庫與回歸驗證
- [ ] `./bin/no vet ./src/std` 無錯誤
- [ ] `go test -count=1 ./build/... ./parser/...` 既有測試無回歸
- [ ] `./bin/no run tests/str-test.no` 通過（解除 improve-str-arr-vec-methods Task 26 阻塞）

## Phase 5: 連帶驗證（improve-str-arr-vec-methods 解除阻塞）
- [ ] `improve-str-arr-vec-methods` 的 Task 24 SubTask 24.2（`./bin/no run tests/arr-test.no` 全部通過）可勾選
- [ ] `improve-str-arr-vec-methods` 的 Task 26 SubTask 26.2（`./bin/no run tests/str-test.no` 全部通過）可勾選
- [ ] `improve-str-arr-vec-methods` 的 Task 27 SubTask 27.3（runtime 驗證）可勾選
