# Checklist

## Phase 1: 核心功能

- [x] `src/parser/ast.go` 已定義 `FunctionType` struct，含 `Token`、`Params`、`Results` 欄位，並實作 `String()`、`Pos()`、`End()`、`TokenPos()`、`Type()` 方法
- [x] `typeString`（ast.go 第 144 行）新增 `*FunctionType` 分支，輸出格式如 `fn(i64)i64`
- [x] `src/parser/parser.go` 新增 `parseFunctionType()` 方法，正確解析 `fn (params) (results)?`
- [x] `parseTypeExpression` 在 IDENT 分支檢查 `fn` 並呼叫 `parseFunctionType()`
- [x] `parseFunctionBody` 參數型別解析讀到 `fn` 時呼叫 `parseFunctionType()`
- [x] `isFunctionDefinition`（parser.go 第 1510 行）允許 `fn` 後的巢狀 `(...)` 通過
- [x] `src/build/llvm/types.go` 的 `mapToLLVMType` 新增 `*parser.FunctionType` 分支回傳 `void (...)*`
- [x] `src/build/llvm/call.go` 的 `generateCallExpression` 能辨識 FunctionType 變數並產生 `call void %ptr(...)` 間接呼叫
- [x] `generateCallArg` 對 FunctionType 引數產生 `bitcast void (...)* @name to void (...)*`
- [x] `src/build/llvm/stmt.go` 對 FunctionType 參數配置指標型別棧空間
- [x] `src/build/transpiler.go` 的 `substituteType`、`collectUnionNamesFromType`、`inferExprType` 新增 `*FunctionType` 分支
- [x] `tests/fn-type-params.no` 已建立且包含：(a) 無參數回呼、(b) 帶參數回呼 兩種情境
- [x] `make no && ./no run tests/fn-type-params.no` 輸出 `ok: greet` 與 `ok: apply`

## Phase 2: runner.no 復原

- [x] `src/test/runner.no` 恢復 `test-run = (name str, fn fn ()) (passed i64, failed i64)` 定義
- [x] `tests/runner-callback.no` 已建立且呼叫 `test-run` 並驗證計數正確

## Phase 3: 驗證與交付

- [x] `make no` 編譯成功，無錯誤
- [x] `make lsp` 編譯成功，無錯誤
- [x] `./no run tests/err.no` 通過（8/8）
- [x] `./no run tests/time.no` 通過（7/7）
- [x] `./no run tests/generics.no` 通過（6/6）
- [x] `./no run tests/fs-struct.no` 通過
- [x] `./no run tests/fn-type-params.no` 通過
- [x] `no vet` 標準庫無新錯誤
- [x] `make package` 產出 `bin/vscode-nolang-*.vsix`
