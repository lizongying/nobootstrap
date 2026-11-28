# Tasks

## Phase 1: 具名函式作為參數（核心功能）

- [x] Task 1: 新增 `FunctionType` AST 節點
  - [x] SubTask 1.1: 在 `src/parser/ast.go` 定義 `FunctionType` struct，欄位：`Token`、`Params []*Parameter`、`Results []*Parameter`，實作 `String()`、`Pos()`、`End()`、`TokenPos()`、`Type()` 介面方法（參考 `NamedType` 樣式）
  - [x] SubTask 1.2: 在 `typeString`（ast.go 第 144 行）switch 新增 `*FunctionType` 分支，輸出格式如 `fn(i64)i64`（無空格，方便型別比對）
  - [x] SubTask 1.3: 確認 `Type` 介面（ast.go）已涵蓋 `FunctionType`，無需修改介面本身

- [x] Task 2: 擴充 parser 支援函式型別語法
  - [x] SubTask 2.1: 在 `src/parser/parser.go` 新增 `parseFunctionType()` 方法，解析 `fn (params) (results)?`，回傳 `*FunctionType`。`params`/`results` 沿用既有 `parseFunctionBody` 的參數解析格式（`name type` 以空白分隔，逗號分隔參數）
  - [x] SubTask 2.2: 在 `parseTypeExpression`（parser.go 第 5675 行）的 `case lexer.IDENT:` 分支開頭檢查 `p.currentToken.Literal == "fn"`，若是則呼叫 `parseFunctionType()` 並回傳
  - [x] SubTask 2.3: 在 `parseFunctionBody`（parser.go 第 6059 行附近）的參數型別解析處，當讀到 `fn` 時呼叫 `parseFunctionType()` 而非 `parseTypeExpression`
  - [x] SubTask 2.4: 修改 `isFunctionDefinition`（parser.go 第 1510 行）的參數掃描循環，當遇到 `fn` IDENT 時，跳過隨後的 `(...)` 與選用的 `(...)` 回傳列表（沿用 LPAREN/RPAREN 巢狀計數策略）

- [x] Task 3: 擴充 LLVM 型別映射
  - [x] SubTask 3.1: 在 `src/build/llvm/types.go` 的 `mapToLLVMType` 新增 `*parser.FunctionType` 分支，回傳 `"void (...)*"`（因 Nolang 採 void + by-reference 慣例，所有函式指標統一為此型別）
  - [x] SubTask 3.2: 在 `types.go` 中若有型別大小/對齊計算（如 `typeSize`），新增 FunctionType 分支回傳指標大小（8 bytes on 64-bit）

- [x] Task 4: 新增間接呼叫路徑
  - [x] SubTask 4.1: 在 `src/build/llvm/call.go` 的 `generateCallExpression`（第 285 行）開頭，檢查 `expr.Function` 是否為 `*parser.Identifier` 且其型別（查 `g.varTypes`）為 `"fn"` 或 FunctionType 字串化結果；若是，進入間接呼叫分支
  - [x] SubTask 4.2: 間接呼叫分支：載入 `%fnPtr = load void (...)*, void (...)** %varAddr`，生成 `call void %fnPtr(...)`，引數處理沿用 `generateCallArg`
  - [x] SubTask 4.3: 確認間接呼叫結果（void +by-reference）與直接呼叫一致，不需額外 return value 處理

- [x] Task 5: 新增函式指標引數傳遞
  - [x] SubTask 5.1: 在 `generateCallArg`（call.go 第 86 行）中，當引數為 `*parser.Identifier` 且其型別為 FunctionType 時，生成 `%ptr = bitcast void (...)* @<funcName> to void (...)*` 並回傳 `%ptr`
  - [x] SubTask 5.2: 在 `src/build/llvm/stmt.go` 的函式定義參數配置處，當參數型別為 FunctionType 時，以指標型別配置棧空間（`alloca void (...)*`）並 `store` 引數

- [x] Task 6: 擴充 transpiler 型別檢查
  - [x] SubTask 6.1: 在 `src/build/transpiler.go` 的 `substituteType`（第 1988 行）新增 `*parser.FunctionType` 分支，原樣回傳
  - [x] SubTask 6.2: 在 `collectUnionNamesFromType`（第 2805 行）新增 `*parser.FunctionType` 分支，不收集任何 union 名稱直接回傳
  - [x] SubTask 6.3: 在 `inferExprType`（第 163 行）新增對 `*parser.Identifier` 且解析到 FunctionType 時回傳 `"fn"`；對 `*parser.FunctionLiteral` 暫回 `"fn"`（Phase 2 再精確推導）

- [x] Task 7: 撰寫 Phase 1 測試
  - [x] SubTask 7.1: 建立 `tests/fn-type-params.no`，包含：(a) 定義 `greet = () { print('hi') }`、(b) 定義 `test-run = (name str, fn fn ()) { print('run:', name); fn() }`、(c) `main` 呼叫 `test-run('hello', greet)` 並驗證輸出 `hi`
  - [x] SubTask 7.2: 於測試中加入帶參數的回呼：`add-one = (n i64) (r i64) { r = n + 1 }`、`apply = (n i64, fn fn (n i64) (r i64)) (out i64) { out = fn(n) }`，驗證 `apply(41, add-one)` 得 42
  - [x] SubTask 7.3: 執行 `make no && ./no run tests/fn-type-params.no`，確認輸出 `ok: greet`、`ok: apply`

## Phase 2: 匿名函式字面值與 runner.no 復原

- [x] Task 8: 復原 `src/test/runner.no` 的 `test-run`
  - [x] SubTask 8.1: 在 `src/test/runner.no` 恢復 `test-run = (name str, fn fn ()) (passed i64, failed i64) { ... }`，於函式體內呼叫 `fn()` 並計數 passed/failed
  - [x] SubTask 8.2: 確認 `src/test/assert.no` 與 runner.no 介面相容，若 assert-no/test-fail 仍以全域變數計數，則 test-run 包裝之
  - [x] SubTask 8.3: 撰寫 `tests/runner-callback.no`，呼叫 `test-run('greet', greet)` 並驗證計數正確

- [ ] Task 9: 支援匿名函式字面值作為引數（可選，視 Phase 1 結果決定是否納入）
  - [ ] SubTask 9.1: 確認 `FunctionLiteral` AST 節點（ast.go 第 377 行）已存在，評估其在 codegen 中是否能產生具名 LLVM 函式（如 `__anon_0`）並回傳指標
  - [ ] SubTask 9.2: 若可行，在 `generateCallArg` 中新增 `*parser.FunctionLiteral` 分支，生成臨時具名函式後取址傳遞
  - [ ] SubTask 9.3: 若不可行，於 spec.md 補註限制並略過此 task

## Phase 3: 驗證與交付

- [x] Task 10: 回歸測試
  - [x] SubTask 10.1: 執行 `make no` 確認編譯成功
  - [x] SubTask 10.2: 執行 `make lsp` 確認 LSP 編譯成功
  - [x] SubTask 10.3: 執行 `./no run tests/err.no`、`tests/time.no`、`tests/generics.no`、`tests/fs-struct.no`、`tests/fn-type-params.no` 全數通過
  - [x] SubTask 10.4: 執行 `no vet`（依專案慣例）確認標準庫無新錯誤

- [x] Task 11: 打包交付
  - [x] SubTask 11.1: 執行 `make package` 產出 `bin/vscode-nolang-*.vsix`
  - [x] SubTask 11.2: 確認 vsix 檔案存在且大小合理

# Task Dependencies
- Task 2 depends on Task 1（parser 需先有 FunctionType 節點）
- Task 3, Task 6 可與 Task 2 並行（不同檔案）
- Task 4 depends on Task 3（codegen 需型別映射）
- Task 5 depends on Task 3, Task 4
- Task 7 depends on Task 1-6 全部完成
- Task 8 depends on Task 7（runner.no 復原需核心功能穩定）
- Task 9 depends on Task 8（可選，不阻塞交付）
- Task 10 depends on Task 7, Task 8
- Task 11 depends on Task 10
