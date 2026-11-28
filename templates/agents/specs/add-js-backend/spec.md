# Nolang JavaScript 后端 Spec

## Why

Nolang 目前僅能透過 LLVM 工具鏈編譯為原生可執行檔，或透過 Direct WASM 後端編譯為 WebAssembly。為了讓 Nolang 程式能直接運行於 Node.js 與瀏覽器環境、並能無縫復用龐大的 JavaScript 生態系，需要新增一個 JavaScript 後端：直接從 Nolang AST 發射 JS 原始碼，並在生成階段進行類型擦除（type erasure）——因為 JS 為動態型別，所有 Nolang 的型別標註在生成時直接丟棄，僅保留執行時語義。

同時，為了讓 Nolang 程式能呼叫既有 JS API（如 `console`、`fs`、`http`），需要一個內建的 JS 相容層，作為預設的「第三方包」以 `# js/...` 語法匯入，模組名稱自動遵循 Nolang 的小寫中劃線命名風格。

## What Changes

- **新增 JS 後端 `src/build/js/`**：直接從 Nolang AST 發射 JavaScript 原始碼（ES2020+），在生成階段執行類型擦除——所有型別標註（`x int`、`fn f(a str) bool`、`vec[T]`、`[N]T`、`?T` 等）在 JS 輸出中完全不保留，僅生成執行時行為
- **語言構造對應**：
  - `let x = e` / `x = e` → `let x = e;` / `x = e;`
  - `fn name(params) T { ... }` → `function name(params) { ... }`（型別擦除）
  - `struct Name { fields }` → `class Name { constructor(fields) { ... } }`
  - `if`/`else` → `if`/`else`
  - `for [i..n]` / `for x in arr` → `for (let i = ...; ...)` / `for (const x of arr)`
  - `match` → `switch`（含 `in` 模式 → `case`）
  - `print(...)` → `console.log(...)`
  - `vec[T]{...}` / `arr[N]{...}` → JS `Array`
  - `map[K]V` / `[K]V` → JS `Map` 或 plain object
  - `?T` (option) → `null` / value，`ok(x)` → `x`
  - 平台標註 `#{linux-amd64}` 等：JS 後端一律過濾為「JS 目標」分支（保留 `#{js}` 對應分支，無則保留未標註程式碼）
- **新增 `#{js}` 平台標註**：與現有 6 個平台標註同機制，用於在 Nolang 源碼中撰寫 JS 專屬分支
- **新增 JS 相容層 `src/js/`**：內建 JS 模組，作為預設第三方包，每個 `.no` 檔案以 Nolang 語法宣告包裝對應的 JS API；模組名稱遵循小寫中劃線風格（如 `console-log`、`fs-read-file`、`http-fetch`）
- **匯入解析擴展**：`Transpiler.resolveUse` 新增 `js/` 前綴解析——`# js/console-log` 載入 `src/js/console-log.no`（透過 embed.FS）；與 `std/` 機制平行
- **建構整合**：`BuildOptions` 新增 `UseJS bool` 欄位；`no build` 新增 `--js` 旗標；新增 `BuildJS(inputPath, opts) (string, error)` 函式，輸出 `.js` 檔案，可由 `node` 直接執行
- **`no run --js`**：編譯為 JS 後以 `node` 執行（若 PATH 中有 node）
- **範例專案**：在 `example/js-test/` 新增測試專案，展示型別擦除、`# js/...` 匯入與 JS API 呼叫

## Impact

- **Affected specs**:
  - `add-wasm-playground`：Direct WASM 後端與 JS 後端共享「直接從 AST 發射」的設計模式，但目標完全不同（WASM 二進制 vs JS 原始碼）；互不衝突
  - 現有 6 個平台標註 spec：新增 `#{js}` 為第 7 個標註
- **Affected code**:
  - `src/build/js/`（新）：JS codegen（generator.go / stmt.go / expr.go / builtin.go / types.go）
  - `src/js/`（新）：內建 JS 相容模組（.no 檔案）
  - `src/std_embed.go`：新增 `//go:embed js` 暴露 JS 相容層 FS
  - `src/build/transpiler.go`：`resolveUse` 新增 `js/` 分支；平台過濾新增 `js` 目標
  - `src/build/builder.go`：新增 `BuildJS` 函式；`BuildOptions.UseJS`
  - `src/cmd/no/main.go`：`buildCommand` / `runCommand` 新增 `--js` 旗標
  - `example/js-test/`（新）：範例專案
  - `Makefile`：可選新增 `js-test` 目標

## ADDED Requirements

### Requirement: JS 後端代碼生成

Nolang 編譯器 SHALL 新增 JS 後端，位於 `src/build/js/`，直接從 `*parser.Program` 發射 JavaScript 原始碼字串。生成過程 SHALL 執行類型擦除——所有 Nolang 型別標註在 JS 輸出中完全不保留。

#### Scenario: 基本變數與函式

- **WHEN** 使用者以 `--js` 編譯以下 Nolang 程式：
  ```nolang
  x int = 5
  name str = "Alice"
  fn add(a int, b int) int { return a + b }
  print(add(x, 10))
  ```
- **THEN** 生成的 JS 程式碼不包含 `int`、`str` 等型別標註
- **AND** 等價於：
  ```javascript
  let x = 5;
  let name = "Alice";
  function add(a, b) { return a + b; }
  console.log(add(x, 10));
  ```
- **AND** 以 `node` 執行輸出 `15`

#### Scenario: 結構體與方法

- **WHEN** Nolang 程式包含 `struct Point { x int, y int }` 與方法 `fn Point.distance() float { ... }`
- **THEN** JS 後端生成 `class Point { constructor(x, y) { this.x = x; this.y = y; } distance() { ... } }`
- **AND** 方法內部的型別標註全部擦除

#### Scenario: 控制流

- **WHEN** Nolang 程式包含 `for [0..10]`、`for x in arr`、`match` 表達式
- **THEN** 分別生成 `for (let i = 0; i < 10; i++)`、`for (const x of arr)`、`switch` 敘述
- **AND** `match` 中的 `in` 模式轉為 `case` 標籤

#### Scenario: 集合型別

- **WHEN** Nolang 程式使用 `vec[int]{1,2,3}`、`arr[4]str`、`map[str]int`
- **THEN** 分別生成 JS `Array`、`Array`、`Map` 或 plain object
- **AND** 集合的型別參數在 JS 輸出中不保留

#### Scenario: Option 型別

- **WHEN** Nolang 程式使用 `?int`、`ok(x)`、`match` option
- **THEN** `?int` 映射為 `null | number`，`ok(x)` 映射為 `x`
- **AND** option 的型別參數擦除

### Requirement: `#{js}` 平台標註

Nolang SHALL 新增 `#{js}` 平台標註，與現有 6 個標註（`#{linux-amd64}` 等）採用相同的語法與過濾機制。

#### Scenario: JS 專屬程式碼分支

- **WHEN** Nolang 源碼包含 `#{js}` 標註的語句
- **AND** 編譯目標為 JS
- **THEN** 該語句被保留並編譯為 JS
- **WHEN** 編譯目標為其他平台（linux/macos/windows/wasi）
- **THEN** 該語句被過濾移除

#### Scenario: 非 JS 標註在 JS 後端

- **WHEN** Nolang 源碼包含 `#{linux-amd64}` 標註的語句
- **AND** 編譯目標為 JS
- **THEN** 該語句被過濾移除（與 wasm32-wasi 目標過濾 `#{linux-amd64}` 一致）

### Requirement: JS 相容層 `src/js/`

Nolang SHALL 內建 JS 相容層，位於 `src/js/`，作為預設的第三方包。每個 `.no` 檔案以 Nolang 語法宣告包裝對應的 JS API，模組名稱遵循小寫中劃線風格。

#### Scenario: 匯入 JS 相容模組

- **WHEN** Nolang 源碼包含 `# js/console-log`
- **THEN** 編譯器從內嵌的 `src/js/console-log.no` 載入模組
- **AND** 該模組以 Nolang 語法宣告 `console-log` 函式，內部以 FFI 或 JS 後端原生機制呼叫 JS `console.log`
- **AND** 在 JS 後端編譯時，呼叫直接映射為 `console.log`

#### Scenario: 模組命名規範

- **WHEN** 新增 JS 相容層模組
- **THEN** 檔案名稱必須為小寫中劃線（如 `fs-read-file.no`、`http-fetch.no`）
- **AND** 模組的 ShortName 為檔名去掉 `.no` 與目錄前綴

#### Scenario: embed 整合

- **WHEN** 建構 `no` 二進制
- **THEN** `src/js/` 目錄下所有 `.no` 檔案透過 `//go:embed js` 嵌入
- **AND** 與 `//go:embed std` 機制平行

### Requirement: `no build --js` 命令

`no build` 命令 SHALL 支援 `--js` 旗標，將 Nolang 源碼編譯為 JavaScript 檔案。

#### Scenario: 編譯為 JS 檔案

- **WHEN** 執行 `no build --js main.no`
- **THEN** 編譯器繞過 LLVM 工具鏈
- **AND** 生成 `dist/<package-name>.js` 檔案
- **AND** 該檔案可由 `node dist/<package-name>.js` 直接執行
- **AND** 輸出 stdout 與 Nolang 原生執行結果一致（在 JS 後端支援的語言子集內）

#### Scenario: 指定輸出路徑

- **WHEN** 執行 `no build --js -o app.js main.no`
- **THEN** 生成 `app.js` 檔案

### Requirement: `no run --js` 命令

`no run` 命令 SHALL 支援 `--js` 旗標，編譯為 JS 後以 `node` 執行。

#### Scenario: 編譯並執行

- **WHEN** 執行 `no run --js main.no`
- **AND** PATH 中存在 `node`
- **THEN** 編譯為 JS 至臨時檔案
- **AND** 以 `node <tmp.js>` 執行
- **AND** stdout/stderr 串流至終端

#### Scenario: node 不存在

- **WHEN** 執行 `no run --js main.no`
- **AND** PATH 中不存在 `node`
- **THEN** 報錯 `node not found in PATH; install Node.js to run JS backend output`

## MODIFIED Requirements

### Requirement: 匯入路徑解析

`Transpiler.resolveUse` SHALL 新增 `js/` 前綴解析分支，與 `std/` 機制平行。

#### Scenario: 解析 `js/` 路徑

- **WHEN** Nolang 源碼包含 `# js/<module-name>`
- **THEN** 從內嵌的 `src/js/<module-name>.no` 載入
- **AND** 若檔案不存在，報錯 `js compatibility module not found: <module-name>`

### Requirement: 平台變體過濾

平台過濾邏輯 SHALL 新增 `js` 作為有效目標平台，對應 `#{js}` 標註。JS 後端編譯時：
- 保留 `#{js}` 標註的語句
- 過濾 `#{linux-amd64}`、`#{linux-arm64}`、`#{win-amd64}`、`#{win-arm64}`、`#{mac-amd64}`、`#{mac-arm64}`、`#{wasi-wasm32}` 標註的語句
- 保留未標註的語句

### Requirement: 建構選項

`BuildOptions` SHALL 新增 `UseJS bool` 欄位。當 `UseJS` 為 true 時，`buildWithPkg` 改走 JS 後端路徑，不呼叫 LLVM 工具鏈。
