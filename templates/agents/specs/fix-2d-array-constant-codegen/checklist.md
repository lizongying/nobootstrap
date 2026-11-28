# Checklist

## 已完成修改驗證（工作區既有修改）

- [x] Parser 三處修改已存在（isArrayDecl / parseLetStatement / parseTypeExpression）
- [x] types.go 新增 arrayTypeToLLVM 與 extractArrayElemType 函式
- [x] stmt.go varLLVMType 支援巢狀 ArrayType 與 IndexExpression case
- [x] generator.go 全域變數發出支援 `[` 開頭的 LLVM 陣列型別
- [x] expr.go IndexExpression codegen 處理 2D 陣列與 pointer-to-array

## 待修復項目

- [ ] vec store 路徑型別推導修復
  - 修改 `src/build/llvm/expr.go` 第 2177-2187 行
  - 不再假設 `val` 永遠為 i64
  - 對齊 arr.set 路徑（第 2125-2142 行）的策略
  - 使用 `g.intExprLLVMType(expr.Value)` 取得實際型別

## 最終驗證

- [ ] `make no` 通過
- [ ] `./bin/no build src/std/hash/blake2.no` 通過
  - 不再出現 `use of undefined value '%BLAKE2B-SIGMA'`
  - 不再出現 `%and.tmp.X defined with type 'i32' but expected 'i64'`
- [ ] `./bin/no build tests/map.no` 通過
- [ ] `./bin/no run tests/map.no` 輸出 `0` 然後 `2`
- [ ] `go test ./build/` 通過無回歸
- [ ] `go test ./parser/` 通過無回歸
- [ ] `go test ./fmt/` 通過無回歸

## 不變項目驗證

- [ ] 未修改 `src/std/hash/blake2.no` 原始碼
- [ ] 未修改 `tests/map.no` 原始碼
- [ ] 未修改 `.trae/specs/` 下其他 spec 檔案
