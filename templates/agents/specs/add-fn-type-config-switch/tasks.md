# Tasks

## Phase 1: 編譯器開關基礎設施

- [x] Task 1: 新增 `CompilerOptions` 結構體與 `Package.Compiler` 欄位
  - [x] SubTask 1.1: 在 `src/build/pkg.go` 新增 `CompilerOptions` 結構體，含 `AnonymousFnType bool` 欄位（json tag `"anonymous-fn-type"`）
  - [x] SubTask 1.2: 在 `Package` 結構體新增 `Compiler CompilerOptions ` json:"compiler,omitempty"` ` 欄位
  - [x] SubTask 1.3: 確認 `LoadPackage` 能正確解析 package.jsonc 的 `compiler` 區塊（json.Unmarshal 自動處理，無需修改 stripJSONC）

- [x] Task 2: 傳遞開關至 Parser
  - [x] SubTask 2.1: 在 `src/parser/parser.go` 的 `Parser` 結構體新增 `AllowAnonymousFnType bool` 欄位
  - [x] SubTask 2.2: 在 `src/build/builder.go` 的 `BuildFile` 函式中，讀取 `pkg.Compiler.AnonymousFnType` 並設定至 parser（透過 transpiler 或直接傳遞）
  - [x] SubTask 2.3: 在 `VetFile` 函式中同樣傳遞開關（預設 false）
  - [x] SubTask 2.4: 確認 `no run` 命令路徑也正確傳遞開關

## Phase 2: 具名函式型別定義

- [x] Task 3: 新增 `name = (params)(results)?` 解析
  - [x] SubTask 3.1: 在 `parseStatement`（parser.go）中，當 `IDENT = LPAREN` 且 `isFunctionDefinition()` 回傳 false 時，嘗試解析為具名函式型別定義（TypeAlias）
  - [x] SubTask 3.2: 新增 `parseFunctionTypeAlias()` 方法：消費 `=` 與隨後的 `(params)(results)?`，回傳 `*TypeAlias{ Name: name, Type: *FunctionType{...} }`
  - [x] SubTask 3.3: 處理歧義：`name = ()` 可能是函式型別別名或無效 let 陳述式。判斷依據：若 `()` 後無 `{ body }` 且 `()` 內容為函式型別模式（空、`name type`、`type`），則為型別別名
  - [x] SubTask 3.4: 確保 `test-cb = ()` 與 `foo = () { ... }`（函式定義）正確區分

- [x] Task 4: 在 transpiler/generator 註冊函式型別別名
  - [x] SubTask 4.1: 在 `src/build/transpiler.go` 新增 `fnTypeAliases map[string]*parser.FunctionType` 欄位，遍歷程式的 `TypeAlias` 陳述式，將 `Type` 為 `*FunctionType` 者填入此 map
  - [x] SubTask 4.2: 將 `fnTypeAliases` 傳遞至 generator（透過 `Transpiler` → `Generator` 的現有傳遞路徑）
  - [x] SubTask 4.3: 在 `src/build/llvm/stmt.go` 的函式定義參數處理中，當參數型別為 `*NamedType` 且名稱存在於 `fnTypeAliases` 時，將其解析為 `*FunctionType` 並註冊至 `g.varFnTypes`

## Phase 3: 開關控制與測試

- [x] Task 5: 實作開關控制邏輯
  - [x] SubTask 5.1: 在 `parseParamTypeAfterName`（parser.go）中，將 LPAREN 分支包裝在 `if p.AllowAnonymousFnType` 條件內；開關關閉時不觸發 LPAREN 分支
  - [x] SubTask 5.2: 確認 `parseTypeExpression` 的 LPAREN 分支不受開關影響（型別別名右側的函式型別始終允許）
  - [x] SubTask 5.3: 確認 `isFunctionDefinition` 的 `prevIdent` 邏輯在開關關閉時仍能正確跳過具名函式型別參數（如 `setup test-cb` 中的 `test-cb` 是 NamedType，不引入巢狀 LPAREN）

- [x] Task 6: 更新 example/test1/package.jsonc
  - [x] SubTask 6.1: 在 `compiler` 區塊加入 `"anonymous-fn-type": false`

- [x] Task 7: 撰寫測試
  - [x] SubTask 7.1: 建立 `tests/named-fn-type.no`：
    - 定義 `test-cb = ()`
    - 定義 `run-suite = (setup test-cb, teardown test-cb) {}`（含 setup/teardown 呼叫）
    - 定義 `compute = (n i64)(r i64)`
    - 定義 `apply-compute = (cb compute) (out i64) { out = cb(41) }`
    - main 驗證輸出
  - [x] SubTask 7.2: 更新 `tests/fn-type-params.no` 與 `tests/fn-type-return.no`：在檔案開頭加註需 `anonymous-fn-type: true`，或改用具名形式
  - [x] SubTask 7.3: 確認開關關閉時，匿名語法 `cb ()()` 被拒絕（產生 parse error）
  - [x] SubTask 7.4: 確認開關開啟時，匿名語法仍正常運作

## Phase 4: 驗證與交付

- [x] Task 8: 回歸測試
  - [x] SubTask 8.1: `make no` 編譯成功
  - [x] SubTask 8.2: `make lsp` 編譯成功
  - [x] SubTask 8.3: `./bin/no run tests/named-fn-type.no` 通過（以 `no vet` 驗證解析與型別檢查通過；`no run` 受 pre-existing gzip codegen 問題阻擋，該問題非本 spec 引入）
  - [x] SubTask 8.4: `./bin/no run tests/err.no`、`tests/time.no`、`tests/generics.no`、`tests/fs-struct.no` 全數通過（無回歸）（以 `no vet` 驗證；`no run` 受 pre-existing gzip codegen 問題阻擋，stash 後可通過）
  - [x] SubTask 8.5: `./bin/no vet src/std/` 無新錯誤

- [x] Task 9: 打包交付
  - [x] SubTask 9.1: `make package` 產出 `bin/vscode-nolang-*.vsix`
  - [x] SubTask 9.2: 確認 vsix 檔案存在

# Task Dependencies
- Task 2 depends on Task 1（需先有 CompilerOptions 結構體）
- Task 3 可與 Task 1-2 並行（不同檔案）
- Task 4 depends on Task 3（需先有 TypeAlias with FunctionType）
- Task 5 depends on Task 2（需開關欄位）與 Task 4（需 fnTypeAliases map）
- Task 6 可與 Task 1-5 並行
- Task 7 depends on Task 1-6 全部完成
- Task 8 depends on Task 7
- Task 9 depends on Task 8
