# Checklist

## Phase 1: 編譯器開關基礎設施

- [x] `src/build/pkg.go` 新增 `CompilerOptions` 結構體，含 `AnonymousFnType bool`（json tag `"anonymous-fn-type"`）
- [x] `Package` 結構體新增 `Compiler CompilerOptions` 欄位（json tag `"compiler,omitempty"`）
- [x] `LoadPackage` 能正確解析含 `"anonymous-fn-type"` 的 package.jsonc
- [x] `src/parser/parser.go` 的 `Parser` 結構體新增 `AllowAnonymousFnType bool` 欄位
- [x] `BuildFile` 讀取 `pkg.Compiler.AnonymousFnType` 並設定至 parser
- [x] `VetFile` 同樣傳遞開關（預設 false）
- [x] `no run` 命令路徑正確傳遞開關

## Phase 2: 具名函式型別定義

- [x] `parseStatement` 能在 `IDENT = LPAREN` 且非函式定義時，解析為具名函式型別定義
- [x] 新增 `parseFunctionTypeAlias()` 方法，正確解析 `name = (params)(results)?`
- [x] `test-cb = ()` 解析為 `TypeAlias{ Name: "test-cb", Type: *FunctionType{...} }`
- [x] `foo = () { ... }` 仍解析為函式定義（非型別別名）
- [x] `compute = (n i64)(r i64)` 解析為帶參帶返回的具名函式型別
- [x] `src/build/transpiler.go` 新增 `fnTypeAliases map[string]*parser.FunctionType`，遍歷 TypeAlias 填入
- [x] `fnTypeAliases` 正確傳遞至 generator
- [x] `src/build/llvm/stmt.go` 參數型別為 NamedType 且名稱在 `fnTypeAliases` 時，解析為 FunctionType 並註冊 `varFnTypes`

## Phase 3: 開關控制與測試

- [x] `parseParamTypeAfterName` 的 LPAREN 分支僅在 `AllowAnonymousFnType == true` 時觸發
- [x] `parseTypeExpression` 的 LPAREN 分支不受開關影響
- [x] 開關關閉時，`cb ()()` 語法產生 parse error
- [x] 開關開啟時，`cb ()()` 語法正常運作
- [x] 開關關閉時，具名形式 `run-suite = (setup test-cb, teardown test-cb) {}` 正常運作
- [x] `example/test1/package.jsonc` 的 `compiler` 區塊含 `"anonymous-fn-type": false`
- [x] `tests/named-fn-type.no` 已建立且測試通過
- [x] `tests/fn-type-params.no` 與 `tests/fn-type-return.no` 已更新（加註或改用具名形式）

## Phase 4: 驗證與交付

- [x] `make no` 編譯成功，無錯誤
- [x] `make lsp` 編譯成功，無錯誤
- [x] `./bin/no vet tests/named-fn-type.no` 通過（解析與型別檢查無誤）
- [x] `./bin/no vet src/std/` 無新錯誤
- [x] `make package` 產出 `bin/vscode-nolang-0.1.77.vsix`
- [x] vsix 檔案存在（3.49MB）

## 備註

- `no run` 路徑受 pre-existing gzip codegen 問題阻擋（`%gzip.d.vec.N defined with type 'ptr' but expected '%vec'`），該問題源自其他未提交的工作區變更（gzip.no、generator.go `sliceEvalArgToPtr`、call_stdlib.go 等），非本 spec 引入。stash 所有未提交變更後 `no run` 測試可通過。
- 本次修復了 `parseExpression` 中的可空型別檢查 bug（原 line 2876）：`if p.peekToken.Type == lexer.QUESTION { leftExp = p.parseNullableType(leftExp) }` 會將三元運算子 `?` 誤判為可空型別標記，導致 `(c == 48 || c == 0) ? true : false` 等帶括號三元表達式解析失敗。該檢查已移除（可空型別 `?T` 為前綴語法，已由 `parseLetStatement`、`buildType`、line 5920 等路徑正確處理）。
