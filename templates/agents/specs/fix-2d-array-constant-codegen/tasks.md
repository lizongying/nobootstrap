# Tasks

大部分的 parser 與 codegen 修改已存在於工作區（使用者已完成）。
本 spec 聚焦於剩餘的 vec store 型別推導修復與最終驗證。

## 階段一：已完成（工作區已存在修改，僅供參考）

- [x] Task 1: Parser 識別 `[N][M]T` 巢狀陣列型別
  - `isArrayDecl` 偵測（parser.go 第 958 行）
  - `parseLetStatement` 遞迴解析（parser.go 第 2209 行）
  - `parseTypeExpression` 遞迴解析（parser.go 第 6514 行）

- [x] Task 2: 新增 LLVM 型別轉換工具
  - `arrayTypeToLLVM`（types.go 第 121 行）
  - `extractArrayElemType`（types.go 第 137 行）

- [x] Task 3: varLLVMType 支援巢狀 ArrayType
  - ArrayType 路徑（stmt.go 第 552-553 行）
  - IndexExpression case（stmt.go 已新增）

- [x] Task 4: 全域變數發出支援原始 LLVM 陣列型別
  - generator.go 第 646-647 行新增 `strings.HasPrefix(llvmType, "[")` 分支

- [x] Task 5: IndexExpression codegen 處理 2D 陣列與 pointer-to-array
  - expr.go 已修改處理 `strings.HasPrefix(t, "[")` 與 `strings.HasSuffix(t, "*")`

## 階段二：待完成

- [ ] Task 6: 修復 vec store 路徑的型別推導
  - 檔案：`src/build/llvm/expr.go`
  - 位置：第 2177-2187 行
  - 問題：當 `val` 為 i32 暫存器（如 `and i32` 運算結果）時，
    `trunc i64 %val to i32` 會造成型別不匹配錯誤
  - 修復方向：對齊 `arr.set` 路徑（第 2125-2142 行）策略
    - 使用 `g.intExprLLVMType(expr.Value)` 取得 val 實際型別
    - srcType == llvmElemType → 跳過
    - srcType == "i64" → trunc
    - llvmElemType == "i64" → zext
    - 其他 → trunc to target
  - 驗證：`./bin/no build src/std/hash/blake2.no` 不再出現
    `%and.tmp.X defined with type 'i32' but expected 'i64'` 錯誤

## 階段三：最終驗證

- [ ] Task 7: 執行完整驗證流程
  - `make no` 通過
  - `./bin/no build src/std/hash/blake2.no` 通過
  - `./bin/no build tests/map.no` 通過
  - `./bin/no run tests/map.no` 輸出 `0` 然後 `2`
  - `go test ./build/ ./parser/ ./fmt/` 通過無回歸

# Task Dependencies

- Task 6 依賴 Task 1-5（已存在工作區的修改）
- Task 7 依賴 Task 6
