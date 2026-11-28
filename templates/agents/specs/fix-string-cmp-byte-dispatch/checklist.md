# Checklist

## 輔助函式（已完成）
- [x] `isSingleCharStringLit` 已定義於 `src/build/llvm/expr.go`
- [x] `isByteValueExpr` 已定義於 `src/build/llvm/expr.go`
- [x] `generateByteCmp` 已定義於 `src/build/llvm/expr.go`（產生 icmp + zext i64）
- [x] `generateByteCmpI1` 已定義於 `src/build/llvm/expr.go`（產生 icmp i1）
- [x] `generateByteArith` 已定義於 `src/build/llvm/expr.go`（處理 +/- 位元組算術）

## isStringExpr 更新（已完成）
- [x] 巢狀 InfixExpression：單字元 StringLiteral 配非字串運算元回傳 false
- [x] 運算子涵蓋 `-`/`+`/`*`

## 分派邏輯（已完成）
- [x] `generateInfix` 在 `isStringExpr` 區塊前加入位元組比較與算術分派
- [x] `generateInfixI1` 在 `isStringExpr` 區塊前加入位元組比較分派

## 型別推論修正（已完成）
- [x] `varLLVMType`（stmt.go:568）在 `isStringExpr` 檢查前加入位元組算術檢查
- [x] `val = c - 'A'` 推導為 `i64` 而非 `%str-long`（IR line 26535: `store i64 %bytarith.sub.15457, i64* %val`）
- [x] `./bin/no build tests/map.no` 不再出現
  `'%bytarith.sub.N defined with type i64 but expected %str-long'` 錯誤

## 回歸驗證
- [x] `make no` 通過
- [ ] `./bin/no build tests/map.no` 通過 — byte-cmp 錯誤已消除，但揭露預存 blake2b
  全域常數 bug（`%BLAKE2B-SIGMA` undefined，直接 build blake2.no 亦重現，非本次變更所致）
- [ ] `./bin/no run tests/map.no` 輸出 `0` 再 `2` — 被 blake2b 預存問題阻擋
- [x] `go test ./build/` 通過無回歸（ok 1.667s）
- [ ] `go test ./parser/ ./fmt/` 通過 — `./fmt/` 通過（ok 1.049s）；`./parser/` 的
  `TestParseMapType` 為預存失敗（stash stmt.go 後仍失敗），`MapType.String()` 回傳
  `hashmap-str-i64` 而測試期望 `[str]i64`，來自 add-map-keyword 工作

## 預存問題（非本次修復範圍）
- blake2b 全域常數 `%BLAKE2B-SIGMA`（`[12][16]i64` 2D 陣列）未定義且型別推導錯誤
  （`[8 x i8]`），阻擋 map.no 完整 build
- `MapType.String()` 回傳 `hashmap-K-V` 但 parser 測試期望 `[K]V`（add-map-keyword 工作）
