# Checklist

## expr.go 型別推導
- [ ] `exprResultLLVMType` 含 `*parser.SliceExpression` case
- [ ] str-long/str-short receiver → 回傳 `%str-long`
- [ ] vec/arr receiver → 回傳 `%vec`
- [ ] `go build ./...` 通過

## expr.go getStrPtr
- [ ] 對 `*parser.IndexExpression` 呼叫 `generateExprPtr`，非空時回傳指標
- [ ] 新增 `%str-short` alloca 路徑（與 %str-long 結構相同）
- [ ] `go build ./...` 通過

## call.go 方法解析
- [ ] `generateCallExpression` 新增 `DotExpression` 接收者分支
- [ ] `generateCallExpression` 新增 `SliceExpression` 接收者分支
- [ ] `generateCallExpression` 新增 `CallExpression` 接收者分支
- [ ] 各分支使用 `exprResultLLVMType` 推導型別
- [ ] 候選名單含 `str-short`/`str-long` → `str` 別名
- [ ] 候選名單含 `llvmTypeToNolang` 基本型別別名
- [ ] 依序查 `funcRetTypes` 與 `builtin.FindBuiltinMethod`
- [ ] `make no` 通過

## stmt.go varLLVMType
- [ ] DotExpression 賦值路徑含 `switch recvExpr.(type)` 區塊
- [ ] 涵蓋 `DotExpression`/`IndexExpression`/`SliceExpression`/`CallExpression`
- [ ] 使用與 call.go 一致的候選名單策略
- [ ] 查 `funcRetTypes`（含 `funcResultLLVMType` fallback）
- [ ] 查 `builtin.FindBuiltinMethod`（含 `Return[0]` 型別映射）
- [ ] `make no` 通過

## 建置驗證
- [ ] `./bin/no build tests/map.no` 通過（或僅因 chacha20-poly1305.no 外部問題失敗）
- [ ] LLVM IR 中不再出現 `call void @()`
- [ ] `./bin/no run tests/map.no` 輸出 `0` 與 `2`

## 回歸驗證
- [ ] `go test ./parser/` 通過
- [ ] `go test ./fmt/` 通過
- [ ] `go test ./build/` 通過
- [ ] `./bin/no build tests/number-generic.no` 通過
- [ ] std/net 模組中 cookie.no、http3.no、tls.no 的切片方法呼叫可正確編譯（若該模組可單獨編譯）

## 範圍控制
- [ ] 未修改 map 功能程式碼（`src/std/map/map.no`、parser 的 MapType 相關邏輯）
- [ ] 未引入 `as` 型別轉型語法支援（屬另一個 spec 範圍）
- [ ] 未修改 chacha20-poly1305.no（屬外部問題，另行處理）
- [ ] 除錯用的 print 陳述式已移除
