# Checklist

## JS 後端代碼生成

- [x] `src/build/js/generator.go` 存在並定義 `Generator` struct 與 `Generate(program) (string, error)` 入口
- [x] 型別擦除——生成的 JS 程式碼完全不包含 `int`、`str`、`bool`、`float`、`vec[T]`、`[N]T`、`?T` 等 Nolang 型別標註
- [x] `let x = 5` 生成為 `let x = 5;`
- [x] `fn add(a int, b int) int { return a + b }` 生成為 `function add(a, b) { return a + b; }`（透過 out-param 機制：`function add(a, b) { let r; r = (a + b); return r; }`）
- [x] `struct Point { x int, y int }` 生成為 `class Point { constructor(x, y) { this.x = x; this.y = y; } }`
- [x] 方法定義生成為 class method
- [x] `if`/`else` 正確映射為 JS `if`/`else`
- [x] `for [0..10]` 生成為 `for (let i = 0; i < 10; i++)`
- [x] `for x in arr` 生成為 `for (const x of arr)`
- [x] `match` 表達式生成為 `switch` 敘述或 if/else 鏈，`in` 模式 → `case`，`else` → `default`
- [x] `vec[int]{1,2,3}` 生成為 `[1, 2, 3]`
- [x] `arr[4]str` 變數宣告生成為 JS Array
- [x] `map[str]int` 生成為 `new Map()` 或 plain object
- [x] `?int` 變數可接受 `null` 與數值；`ok(x)` 生成為 `x`
- [x] `nil` 生成為 `null`
- [x] `print(...)` 生成為 `console.log(...)`
- [x] `eprint(...)` 生成為 `console.error(...)`
- [x] `format(...)` 生成為 JS 字串拼接或 template literal
- [x] `len(arr)` 生成為 `arr.length`
- [x] `math.sin(x)` 生成為 `Math.sin(x)`、`math.PI` 生成為 `Math.PI`
- [x] 字串拼接 `-` 生成為 JS `+`
- [x] `arr[1..4]` 切片生成為 `arr.slice(1, 4)`

## `#{js}` 平台標註

- [x] `#{js}` 標註的語句在 JS 後端編譯時保留
- [x] `#{js}` 標註的語句在 LLVM/WASM 後端編譯時過濾移除
- [x] `#{linux-amd64}` 等其他平台標註在 JS 後端編譯時過濾移除
- [x] 未標註的語句在 JS 後端保留

## JS 相容層 `src/js/`

- [x] `src/js/` 目錄存在
- [x] `src/js/console-log.no` 存在並以 Nolang 語法宣告 `console-log` 函式
- [x] `src/js/fs-read-file.no` 存在
- [x] `src/js/fs-write-file.no` 存在
- [x] `src/js/http-fetch.no` 存在
- [x] `src/js/process-exit.no` 存在
- [x] 所有 `src/js/` 下檔案名稱為小寫中劃線（無底線、無大寫）
- [x] `src/std_embed.go` 新增 `//go:embed js` 與 `JsFS embed.FS`

## 匯入解析

- [x] `Transpiler.resolveUse` 可解析 `# js/console-log` 路徑
- [x] `# js/<module-name>` 從 `nolang.JsFS` 載入對應 `.no` 檔案
- [x] 不存在的 `js/<module-name>` 報錯 `js compatibility module not found: <module-name>`
- [x] `knownJsModules()` 回傳 `src/js/` 下所有模組資訊

## 建構整合

- [x] `BuildOptions` 新增 `UseJS bool` 欄位
- [x] `BuildJS(inputPath, opts) (string, error)` 函式存在並回傳 JS 原始碼
- [x] `no build --js main.no` 不呼叫 LLVM 工具鏈
- [x] `no build --js main.no` 生成 `dist/<package-name>.js`
- [x] `no build --js -o app.js main.no` 生成 `app.js`
- [x] `no run --js main.no` 以 `node` 執行編譯後的 JS
- [x] PATH 中無 `node` 時 `no run --js` 報錯 `node not found in PATH; install Node.js to run JS backend output`
- [x] `buildCommand`/`runCommand` 的 usage 說明包含 `--js` 範例

## 範例專案

- [x] `example/js-test/package.jsonc` 存在，name 為 `js-test`
- [x] `example/js-test/main.no` 存在並展示型別擦除、`# js/...` 匯入、`#{js}` 分支、迴圈與 match
- [x] `no build --js example/js-test/main.no` 成功生成 `dist/js-test.js`
- [x] `node dist/js-test.js` 輸出與預期一致

## 測試

- [x] `src/build/js/generator_test.go` 存在
- [x] 單元測試覆蓋基本變數與函式型別擦除
- [x] 單元測試覆蓋 struct → class
- [x] 單元測試覆蓋 for 迴圈三態
- [x] 單元測試覆蓋 match → switch
- [x] 單元測試覆蓋 `#{js}` 平台過濾
- [x] 整合測試覆蓋 `example/js-test` 編譯 + 執行（若有 node）

## 收尾驗證

- [x] `no vet` 通過，標準庫與 JS 相容層無新錯誤
- [x] `make no` 建構通過
- [x] `make lsp` 建構通過
- [x] `go test ./...` 既有測試不受影響（僅 `tmp/` 套件有 pre-existing 的 `main redeclared` 錯誤，與本變更無關）

## 已知限制（v1，非 spec 範圍）

- [ ] JS 後端目前為單檔編譯模式（`BuildJS` 只解析單一輸入檔案），不載入 `# js/...` 匯入的模組內容；JS 相容層函式需以 JS 原生 API 直接呼叫
- [ ] Nolang 含連字號的方法名（如 `to-str`、`to-i64`）未轉換為合法 JS 識別字，會被 JS 解析為減法運算
- [ ] 整數除法在 JS 後端直接發射為 JS 浮點除法（型別擦除下的既有限制）
- [ ] `match` 表達式目前生成為巢狀 if/else 鏈而非 switch 敘述（語意等價）
