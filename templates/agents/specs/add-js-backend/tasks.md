# Tasks

- [x] Task 1: 建立 JS 後端骨架 `src/build/js/`
  - [x] SubTask 1.1: 建立 `src/build/js/generator.go`，定義 `Generator` struct（`targetGoos`、`targetGoarch`、`indentLevel`、`declaredVars`、`out *strings.Builder` 等欄位）、`NewGenerator()`、`SetTargetPlatform(goos, goarch)`、`Generate(program *parser.Program) (string, error)` 入口
  - [x] SubTask 1.2: 實作平台標註過濾（`#{js}` 保留、其餘 6+1 平台標註在 JS 目標下過濾），參考 `src/build/wasm/generator.go` 的過濾機制
  - [x] SubTask 1.3: 實作頂層結構——先輸出所有 `class`（struct 定義），再輸出所有 `function`（fn 定義），最後輸出頂層語句包裝為 IIFE 或直接執行

- [x] Task 2: 實作敘述（Statement）codegen `src/build/js/stmt.go`
  - [x] SubTask 2.1: `LetStatement` → `let <name> = <expr>;`（型別標註完全擦除；多變數宣告 `let a, b = ...`）
  - [x] SubTask 2.2: `ReturnStatement` → `return <expr>;`；空 return → `return;`
  - [x] SubTask 2.3: `ExpressionStatement` → `<expr>;`
  - [x] SubTask 2.4: `IfExpression`/`IfStatement` → `if (<cond>) { ... } else { ... }`
  - [x] SubTask 2.5: `ForStatement` 三態：`for [i..n]` → `for (let i = ...; i < ...; i++)`、`for x in arr` → `for (const x of arr)`、`for [0..n]` 帶 index
  - [x] SubTask 2.6: `BreakStatement`/`ContinueStatement`（含 label）
  - [x] SubTask 2.7: `BlockStatement` → `{ ... }`
  - [x] SubTask 2.8: `MatchExpression` → `switch` 敘述；`in` 模式 → `case`；`else` → `default`；多行 arm body 用 `{ }` 包裝
  - [x] SubTask 2.9: `FunctionDefinition` → `function <name>(<params>) { ... }`（型別擦除）；方法定義 → class method
  - [x] SubTask 2.10: `StructDefinition` → `class <Name> { constructor(<fields>) { this.<field> = <field>; ... } }`
  - [x] SubTask 2.11: `InterfaceDefinition` → 跳過（JS 無 interface）；可選輸出註解
  - [x] SubTask 2.12: `UseStatement`（`# js/...` 等）→ 轉為 JS `import` 或直接忽略（JS 相容層函式直接以原生 JS 呼叫）
  - [x] SubTask 2.13: `MultiAssignStatement` → `let a, b; [a, b] = f();` 或 `a, b = f()` 風格
  - [x] SubTask 2.14: `DeferStatement` → 不支援，編譯期報錯或轉為 `try/finally`

- [x] Task 3: 實作表達式（Expression）codegen `src/build/js/expr.go`
  - [x] SubTask 3.1: `IntegerLiteral`/`FloatLiteral`/`BooleanLiteral`/`CharLiteral`（char → JS string）/`StringLiteral`（含 raw string）
  - [x] SubTask 3.2: `Identifier` → 直接輸出 name
  - [x] SubTask 3.3: `InfixExpression` → `(<left> <op> <right>)`；注意 Nolang `-` 字串拼接 → JS `+`；`&&`/`||` 直映射
  - [x] SubTask 3.4: `PrefixExpression` → `(<op><expr>)`；`!`/`-` 直映射
  - [x] SubTask 3.5: `CallExpression` → `<callee>(<args>)`；builtins 特判：`print(...)` → `console.log(...)`、`eprint(...)` → `console.error(...)`、`format(...)` → JS template literal 或字串拼接
  - [x] SubTask 3.6: `IndexExpression` → `<arr>[<idx>]`
  - [x] SubTask 3.7: `MemberExpression`/`DotExpression` → `<obj>.<field>`
  - [x] SubTask 3.8: `SliceLiteral`（`vec[T]{...}`、`arr[N]{...}`）→ JS Array literal `[...]`
  - [x] SubTask 3.9: `MapLiteral` → `new Map([...])` 或 plain object `{...}`
  - [x] SubTask 3.10: `SliceExpression`（`arr[1..4]`）→ `arr.slice(1, 4)`
  - [x] SubTask 3.11: `OptionLiteral`/`ok(x)` → `x`；`nil` → `null`
  - [x] SubTask 3.12: `ConditionalExpression`（三元 `? :`）→ JS `(<cond>) ? <then> : <else>`
  - [x] SubTask 3.13: `StructLiteral`（`Point { x: 1, y: 2 }`）→ `new Point(1, 2)`
  - [x] SubTask 3.14: `RangeExpression`（`[a..b]`）→ 用於 for 時展開為邊界；單獨使用 → `Array.from({length: b-a}, (_, i) => i + a)`

- [x] Task 4: 實作 builtin 與標準庫映射 `src/build/js/builtin.go`
  - [x] SubTask 4.1: `print`/`println`/`eprint` → `console.log`/`console.error`
  - [x] SubTask 4.2: `format(fmt, args...)` → JS template literal 或 `util.format`
  - [x] SubTask 4.3: `len(x)` → `x.length`（字串/陣列）或 `x.size`（Map）
  - [x] SubTask 4.4: `math.*` → `Math.*`（`math.sin` → `Math.sin`、`math.PI` → `Math.PI`）
  - [x] SubTask 4.5: `str.*`（拼接、切片）→ JS string methods
  - [x] SubTask 4.6: `vec.push`/`arr.append` → `Array.prototype.push`
  - [x] SubTask 4.7: `os.args` → `process.argv`
  - [x] SubTask 4.8: `time.now()` → `Date.now()`

- [x] Task 5: 建立 JS 相容層 `src/js/`
  - [x] SubTask 5.1: 建立 `src/js/console-log.no`——以 Nolang 語法宣告 `console-log(msg str)` 函式，FFI 標註 `#{js}` 直接呼叫 JS `console.log`
  - [x] SubTask 5.2: 建立 `src/js/fs-read-file.no`——宣告 `fs-read-file(path str) str`，JS 後端映射為 `require('fs').readFileSync`
  - [x] SubTask 5.3: 建立 `src/js/fs-write-file.no`——宣告 `fs-write-file(path str, data str)`
  - [x] SubTask 5.4: 建立 `src/js/http-fetch.no`——宣告 `http-fetch(url str) str`，映射為 `fetch`（Node 18+）或 `http.get`
  - [x] SubTask 5.5: 建立 `src/js/process-exit.no`——宣告 `process-exit(code int)`，映射為 `process.exit`
  - [x] SubTask 5.6: 在 `src/std_embed.go` 新增 `//go:embed js` 與 `JsFS embed.FS`，與 `StdFS` 平行

- [x] Task 6: 匯入解析與平台過濾整合
  - [x] SubTask 6.1: 在 `src/build/transpiler.go` 的 `resolveUse` 新增 `js/` 前綴分支，從 `nolang.JsFS` 載入 `<module-name>.no`；與 `std/` 機制平行
  - [x] SubTask 6.2: 在 `knownStdModules` 旁新增 `knownJsModules()`，回傳 `src/js/` 下所有 `.no` 檔案的 StdModuleInfo
  - [x] SubTask 6.3: 在平台過濾邏輯（`transpiler.go` 與 `llvm/generator.go`、`wasm/generator.go`）新增 `js` 作為有效目標 goos；JS 後端編譯時保留 `#{js}`，過濾其餘平台標註
  - [x] SubTask 6.4: 確保 `no vet` 在 JS 目標下也能驗證（透過 `-target js`）

- [x] Task 7: 建構整合 `src/build/builder.go` 與 `src/cmd/no/main.go`
  - [x] SubTask 7.1: 在 `BuildOptions` 新增 `UseJS bool` 欄位
  - [x] SubTask 7.2: 新增 `BuildJS(inputPath string, opts BuildOptions) (string, error)` 函式：讀源碼 → lexer/parser → `js.Generator.Generate` → 回傳 JS 原始碼字串；參考 `BuildDirectWasm` 流程
  - [x] SubTask 7.3: 在 `buildWithPkg` 中若 `opts.UseJS` 為 true，改走 JS 路徑：呼叫 `BuildJS`，將結果寫入 `dist/<package-name>.js`
  - [x] SubTask 7.4: 在 `src/cmd/no/main.go` 的 `buildCommand` 新增 `--js` 旗標；`--js` 時跳過 LLVM 工具鏈檢查
  - [x] SubTask 7.5: 在 `runCommand` 新增 `--js` 旗標；編譯為 JS 後以 `node <tmp.js>` 執行；PATH 中無 `node` 時報錯
  - [x] SubTask 7.6: 更新 `buildCommand`/`runCommand` 的 usage 說明，新增 `--js` 範例

- [x] Task 7.5: 修復 JS generator 的 out-parameter（Results）處理
  - [x] SubTask 7.5.1: 在 `generateFunctionDefinition` 與 `generateMethod` 中，於函式主體開始前宣告所有 `Results` 為本地變數（如 `let r;`），讓主體內的 `r = ...` 賦值生效
  - [x] SubTask 7.5.2: 對 bare `return` 敘述（`ReturnStatement.ReturnValue == nil`）改為 `return <out-params>;`——單一 out-param: `return r;`；多個 out-param: `return [r1, r2];`
  - [x] SubTask 7.5.3: 函式主體結束時若無顯式 return，自動 emit `return <out-params>;`（與 Nolang 語義一致：函式結束時自動返回 out-params 的當前值）
  - [x] SubTask 7.5.4: 確保無 out-param 的函式保持原行為（bare `return;`、無顯式 return 時不自動補 return）
  - [x] SubTask 7.5.5: 驗證 `add = (a int, b int) (r int) { r = a + b }` 編譯後 `node` 執行輸出 `add: 7`

- [x] Task 8: 範例專案 `example/js-test/`
  - [x] SubTask 8.1: 建立 `example/js-test/package.jsonc`（name: `js-test`，與既有 example 專案結構一致）
  - [x] SubTask 8.2: 建立 `example/js-test/main.no`——展示型別擦除（變數、函式、struct）、`# js/console-log` 匯入、`#{js}` 平台分支、迴圈與 match
  - [x] SubTask 8.3: 驗證 `no build --js example/js-test/main.no` 生成 `dist/js-test.js`，且 `node dist/js-test.js` 輸出正確

- [x] Task 9: 測試 `src/build/js/generator_test.go`
  - [x] SubTask 9.1: 單元測試——基本變數、函式、型別擦除（assert 輸出不含 `int`/`str`）
  - [x] SubTask 9.2: 單元測試——struct → class、method codegen
  - [x] SubTask 9.3: 單元測試——for 迴圈三態、match → switch
  - [x] SubTask 9.4: 單元測試——`#{js}` 平台過濾（保留 `#{js}`、過濾 `#{linux-amd64}`）
  - [x] SubTask 9.5: 整合測試——`example/js-test/main.no` 編譯 + `node` 執行（若有 node）比對 stdout
  - [x] SubTask 9.6: 單元測試——out-parameter 處理（bare `return` → `return <out-params>;`、無顯式 return 時自動補）

- [x] Task 10: 文檔與收尾
  - [x] SubTask 10.1: 執行 `no vet` 確認標準庫與 JS 相容層無新錯誤
  - [x] SubTask 10.2: 執行 `make no` 與 `make lsp` 確認建構通過
  - [x] SubTask 10.3: 執行 `go test ./...` 確認既有測試不受影響

# Task Dependencies

- Task 2, Task 3 可並行（依賴 Task 1 骨架）
- Task 4 依賴 Task 3（CallExpression 處理）
- Task 5 可與 Task 2/3/4 並行（純新增檔案）
- Task 6 依賴 Task 5（需要 `src/js/` 檔案存在才能整合解析）
- Task 7 依賴 Task 1（Generator）與 Task 6（匯入解析）
- Task 7.5（out-param 修復）依賴 Task 2（Statement codegen 已就位）
- Task 8 依賴 Task 7.5（out-param 修復）與 Task 7（需要 `--js` 旗標可用）
- Task 9 依賴 Task 7.5（out-param 修復）與 Task 1-7
- Task 10 依賴 Task 9
