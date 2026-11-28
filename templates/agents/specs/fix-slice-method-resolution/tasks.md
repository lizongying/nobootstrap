# Tasks

實作順序：先補完型別推導（expr.go），再修正方法解析（call.go），最後修正變數型別推導（stmt.go），然後驗證。

## 階段一：型別推導補完（expr.go）

- [ ] Task 1: 新增 SliceExpression case 至 `exprResultLLVMType`
  - 修改 `src/build/llvm/expr.go` 的 `exprResultLLVMType`
  - 當 `v.Left` 型別為 `%str-long` 或 `%str-short` → 回傳 `%str-long`
  - 當 `v.Left` 型別為 `%vec` 或 `%arr` → 回傳 `%vec`
  - 驗證：`go build ./...` 通過

- [ ] Task 2: 擴充 `getStrPtr` 支援 IndexExpression 與 %str-short
  - 在 `src/build/llvm/expr.go` 的 `getStrPtr`
  - 對 `*parser.IndexExpression` 呼叫 `generateExprPtr` 取指標；非空時直接回傳
  - 在既有 `%str-long` alloca 路徑後新增 `%str-short` alloca 路徑（結構相同，型別改為 `%str-short`）
  - 驗證：`go build ./...` 通過

## 階段二：方法解析（call.go）

- [ ] Task 3: 新增 DotExpression 接收者方法解析分支
  - 修改 `src/build/llvm/call.go` 的 `generateCallExpression`
  - 在既有 `IndexExpression` 接收者 `else if` 分支之後新增 `DotExpression` 分支
  - 使用 `exprResultLLVMType(receiverExpr)` 取得 LLVM 型別，剝去 `%` 前綴
  - 組成候選名單：`[srcType]`，若為 `str-short`/`str-long` 追加 `str`；查 `llvmTypeToNolang` 追加基本型別別名
  - 依序查 `funcRetTypes` 與 `builtin.FindBuiltinMethod`，命中時設 `fnName` 與 `methodReceiver`
  - 驗證：`make no` 通過

- [ ] Task 4: 新增 SliceExpression 接收者方法解析分支
  - 同 Task 3 模式，接收者型別為 `*parser.SliceExpression`
  - 驗證：`make no` 通過

- [ ] Task 5: 新增 CallExpression 接收者方法解析分支
  - 同 Task 3 模式，接收者型別為 `*parser.CallExpression`
  - 驗證：`make no` 通過

## 階段三：變數型別推導（stmt.go）

- [ ] Task 6: 擴充 `varLLVMType` 支援非 Identifier 接收者
  - 修改 `src/build/llvm/stmt.go` 的 `varLLVMType`
  - 在 DotExpression 賦值路徑新增 `switch recvExpr.(type)` 區塊
  - 涵蓋 `DotExpression`/`IndexExpression`/`SliceExpression`/`CallExpression`
  - 使用與 call.go 相同的候選名單策略，查 `funcRetTypes`（含 `funcResultLLVMType` fallback）與 `builtin.FindBuiltinMethod`
  - 命中時回傳對應 LLVM 型別
  - 驗證：`make no` 通過

## 階段四：驗證

- [ ] Task 7: map 功能建置驗證
  - 執行 `./bin/no build tests/map.no`
  - 預期：建置成功，不再出現 `call void @()` 錯誤
  - 若因 `chacha20-poly1305.no` 的 `as` 語法錯誤阻擋（與本 spec 無關），記錄為已知外部問題

- [ ] Task 8: map 功能執行驗證
  - 執行 `./bin/no run tests/map.no`
  - 預期輸出兩行：`0` 與 `2`

- [ ] Task 9: 回歸測試
  - 執行 `go test ./parser/ ./fmt/ ./build/`
  - 預期：全部通過，無回歸

- [ ] Task 10: 既有程式碼無回歸驗證
  - 執行 `./bin/no build tests/number-generic.no`
  - 預期：通過（無回歸）

# Task Dependencies

- Task 2 可與 Task 1 平行
- Task 3, 4, 5 依序（同檔案相鄰區域，避免合併衝突）；依賴 Task 1, 2
- Task 6 依賴 Task 3-5（共用候選名單策略）
- Task 7 依賴 Task 1-6
- Task 8 依賴 Task 7
- Task 9, 10 依賴 Task 6
