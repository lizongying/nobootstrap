# Nolang WASM Playground Spec

## Why

Nolang 目前只能透過本地 LLVM 工具鏈（opt + llc + clang）編譯為原生可執行檔，無法在瀏覽器中體驗。為了降低試用門檻並展示語言特性，需要在官方 Docusaurus 文檔站點中嵌入一個「全面完整」的線上 Playground：使用者可以在瀏覽器裡編輯 Nolang 程式碼、獲得 LSP 即時診斷與自動補全、一鍵編譯執行並看到 stdout/stderr。

使用者明確選定 `wasm32-wasi` 作為 Nolang 用戶代碼的編譯目標；Go 寫的 LSP 也需同時編譯為 WASM 以在瀏覽器中提供 IDE 體驗。

## What Changes

- **LLVM 後端 wasm32-wasi 目標支援**：將 `src/build/llvm/generator.go` 中硬編碼的 `target datalayout` / `target triple`（目前固定為 `arm64-apple-macosx15.0.0`）改為按 `-target` 參數動態生成；為 wasm32-wasi 寫入正確的 datalayout 與 triple
- **目標平台解析擴展**：`src/build/builder.go` 的 `parseTargetPlatform` 新增 `wasm32-wasi` → `("wasi", "wasm32")` 映射；`DetectTarget` 不受影響（仍是宿主平台）
- **平台標註擴展**：在現有 6 個平台標註（`#{linux-amd64}` 等）之外新增 `#{wasi-wasm32}`，用於在 Nolang 源碼中編寫 WASI 專屬分支
- **WASI 平台宣告**：`src/build/llvm/decl.go` 中目前大量使用 `runtime.GOOS == "darwin"/"windows"` 判斷目標平台——這是宿主平台而非編譯目標。引入「目標平台感知」的宣告邏輯，為 `wasi` 目標輸出 POSIX 子集宣告（wasi-libc 提供 `open/read/write/close/malloc/free/exit` 等；排除 `fork/execlp/pipe/waitpid/symlink/getuid` 等 WASI 不支援的 API，這些由 Nolang 的 `#{wasi-wasm32}` 標註讓用戶顯式避開或在 std 中存根）
- **連結階段 wasm32-wasi 支援**：`buildLLVMInternal` 偵測 `wasm32-wasi` 目標時，使用 `--target=wasm32-wasi` 並連結 wasi-libc（`-lwasi-libc` 或 `--sysroot=<wasi-sysroot>`）；不連結 ws2_32 等原生平台庫
- **直連 WebAssembly 後端（Direct WASM Backend）**：新增 `src/build/wasm/` 套件，當 `no` 以 wasm 形式運行於瀏覽器（無 LLVM 工具鏈可用）時，直接從 AST 發射 WebAssembly 字節碼（WASM 二進制或 WAT 文本），輸出符合 WASI ABI 的模組（`_start` + `fd_write`/`fd_read`/`proc_exit` 等 import）。此後端在原生 `no` 下可透過 `--wasm-direct` 旗標觸發，用於回歸測試
- **`no` 編譯為 WASM**：新增 Makefile 目標 `make no-wasm`，使用 `GOOS=wasip1 GOARCH=wasm go build` 產出 `docs/static/wasm/no.wasm`；為 `os/exec` 相關程式碼加入 `//go:build !wasm` 約束（WASM 下不可用 `opt/llc/clang`，自動走 Direct WASM 後端）
- **LSP 編譯為 WASM**：新增 Makefile 目標 `make lsp-wasm`，使用 `GOOS=wasip1 GOARCH=wasm go build` 產出 `docs/static/wasm/lsp.wasm`；LSP 的診斷路徑（`VetFile`、`documents`、`completion` 等）不依賴 `os/exec`，可直接運行
- **LSP 瀏覽器 JS Adapter**：新增 `docs/src/playground/lsp-bridge.ts`，使用 `@wasmer/wasi` 載入 `lsp.wasm`，將 CodeMirror 的 JSON-RPC 請求透過 WASI stdin 寫入、從 stdout 讀取回應
- **Docusaurus Playground 頁面**：新增路由 `/playground`，包含 CodeMirror 6 編輯器（Nolang 語法高亮，復用 `src/nolang-prism.js`）、Run 按鈕、Format 按鈕、stdout/stderr 輸出面板、LSP 診斷面板、範例下拉選單。Run 流程：`no.wasm`（wasip1）以 Direct WASM 後端編譯 .no → 用戶 .wasm → `@wasmer/wasi` 即時執行 → 輸出
- **Navbar 與側邊欄整合**：在 `docusaurus.config.ts` 的 navbar 加入「Playground」入口；在 `sidebars.ts` 新增 playground 使用說明文件
- **文檔更新**：新增 `docs/docs/playground.md` 說明 Playground 用法、限制與範例

## Impact

- **Affected specs**: 無（這是首個涉及 WASM/Playground 的 spec）
- **Affected code**:
  - `src/build/llvm/generator.go`：target triple/datalayout 參數化
  - `src/build/llvm/decl.go`：WASI 平台宣告
  - `src/build/builder.go`：`parseTargetPlatform` 擴展、`buildLLVMInternal` 連結分支
  - `src/build/transpiler.go`：平台過濾邏輯加入 `wasi`
  - `src/build/wasm/`（新）：Direct WASM 後端
  - `src/cmd/no/main.go`：`buildCommand` / `runCommand` 增加 `--wasm-direct` 旗標與 wasm 平台預設
  - `Makefile`：`no-wasm` / `lsp-wasm` / `playground` 目標
  - `docs/`：Playground React 組件、路由、navbar、文檔
  - `docs/package.json`：新增 `@wasmer/wasi`、`@wasmer/wasifs`、`codemirror` 等依賴

## ADDED Requirements

### Requirement: wasm32-wasi 編譯目標

Nolang 編譯器 SHALL 支援 `wasm32-wasi` 作為 `-target` 參數值，將 Nolang 源碼編譯為符合 WASI ABI 的 WebAssembly 模組。

#### Scenario: 伺服器端透過 LLVM 工具鏈編譯

- **WHEN** 使用者在裝有 wasi-sysroot 與 LLVM 工具鏈的環境執行 `no build -target wasm32-wasi main.no`
- **THEN** 編譯器產生 datalayout 為 `e-m:e-p:32:32-i64:64-n32:64-S128`、triple 為 `wasm32-wasi` 的 LLVM IR
- **AND** 透過 `llc -mtriple=wasm32-wasi` 與 `clang --target=wasm32-wasi --sysroot=<wasi-sysroot>` 連結產出 `.wasm` 二進制
- **AND** 該 `.wasm` 可被 `wasmtime run` 或 `wasmer run` 執行並輸出預期 stdout

#### Scenario: 瀏覽器端透過 Direct WASM 後端編譯

- **WHEN** 使用者在 Playground 點擊 Run，瀏覽器中的 `no.wasm`（wasip1）收到 Nolang 源碼
- **THEN** `no` 偵測到自身運行於 WASM 環境且無 LLVM 工具鏈，自動走 Direct WASM 後端
- **AND** 直接從 AST 發射 WebAssembly 字節碼（不經過 LLVM IR）
- **AND** 輸出的用戶 `.wasm` 包含 `_start` 函數與 `wasi_snapshot_preview1.fd_write` 等 import
- **AND** Playground 使用 `@wasmer/wasi` 載入並執行該 `.wasm`，將 stdout 顯示於輸出面板

#### Scenario: WASI 不支援的 API

- **WHEN** Nolang 源碼呼叫 WASI 不支援的功能（如 `fork`、`exec`、`pipe`、網路 socket）
- **THEN** 編譯器在 wasm32-wasi 目標下跳過對應的 libc `declare`，並在連結階段產生「undefined symbol」錯誤
- **AND** 錯誤訊息提示使用者使用 `#{wasi-wasm32}` 標註提供 WASI 相容替代方案

### Requirement: `#{wasi-wasm32}` 平台標註

Nolang SHALL 新增 `#{wasi-wasm32}` 平台標註，與現有 6 個標註（`#{linux-amd64}` 等）採用相同的語法與過濾機制。

#### Scenario: WASI 專屬程式碼分支

- **WHEN** Nolang 源碼包含 `#{wasi-wasm32}` 標註的語句
- **AND** 編譯目標為 `wasm32-wasi`
- **THEN** 該語句被保留並編譯
- **WHEN** 編譯目標為其他平台（linux/macos/windows）
- **THEN** 該語句被過濾移除

### Requirement: `no` 與 `lsp` 的 WASM 二進制

建構系統 SHALL 提供 `make no-wasm` 與 `make lsp-wasm` 目標，分別將 `no` 編譯器與 LSP 伺服器以 `GOOS=wasip1 GOARCH=wasm` 編譯為 WebAssembly 模組。

#### Scenario: 編譯 no.wasm

- **WHEN** 執行 `make no-wasm`
- **THEN** 產出 `docs/static/wasm/no.wasm`（wasip1 模組）
- **AND** 該模組可被 `wasmtime run no.wasm -- version` 執行並輸出版本號
- **AND** 該模組在 `wasmtime run no.wasm -- vet <file>` 下能完成語法與語義驗證

#### Scenario: 編譯 lsp.wasm

- **WHEN** 執行 `make lsp-wasm`
- **THEN** 產出 `docs/static/wasm/lsp.wasm`（wasip1 模組）
- **AND** 該模組透過 `@wasmer/wasi` 載入後，能回應 `initialize` JSON-RPC 請求
- **AND** `textDocument/publishDiagnostics` 通知能正確發出

### Requirement: Docusaurus Playground 頁面

Docusaurus 站點 SHALL 新增 `/playground` 路由，提供完整的線上 Nolang 開發體驗。

#### Scenario: 編輯與即時診斷

- **WHEN** 使用者開啟 `/playground`
- **THEN** 顯示 CodeMirror 6 編輯器，內含預設範例程式碼
- **AND** 編輯器支援 Nolang 語法高亮（復用 `nolang-prism.js` 的 Token 規則）
- **AND** 輸入停頓 300ms 後，LSP 發出 `textDocument/publishDiagnostics` 並在「Diagnostics」面板顯示錯誤/警告/提示
- **AND** 診斷項點擊可跳轉到對應原始碼位置

#### Scenario: 一鍵執行

- **WHEN** 使用者點擊「Run」按鈕
- **THEN** Playground 將編輯器內容傳給 `no.wasm`（透過 `@wasmer/wasi`）
- **AND** `no.wasm` 以 Direct WASM 後端編譯產生用戶 `.wasm`
- **AND** Playground 以獨立的 `@wasmer/wasi` 實例執行用戶 `.wasm`
- **AND** stdout 與 stderr 分別顯示於「Output」與「stderr」面板
- **AND** 執行逾時預設 5 秒，逾時自動終止並顯示「Execution timed out」

#### Scenario: 格式化

- **WHEN** 使用者點擊「Format」按鈕
- **THEN** 呼叫 LSP 的 `textDocument/formatting`
- **AND** 編輯器內容被替換為格式化結果
- **AND** 支援 undo

#### Scenario: 範例切換

- **WHEN** 使用者從「Examples」下拉選單選擇範例
- **THEN** 編輯器內容被替換為該範例原始碼
- **AND** 範例至少包含：Hello World、Fibonacci、變數與函數、結構體與方法、match 表達式、標準庫呼叫（math/rand）

### Requirement: LSP 瀏覽器 JS Adapter

Playground SHALL 透過 `lsp-bridge.ts` 將 `lsp.wasm` 包裝為可從 CodeMirror 呼叫的 LSP 客戶端。

#### Scenario: JSON-RPC 橋接

- **WHEN** CodeMirror 觸發 `textDocument/didChange`
- **THEN** `lsp-bridge.ts` 將 JSON-RPC 訊息寫入 `lsp.wasm` 的 WASI stdin
- **AND** 從 `lsp.wasm` 的 WASI stdout 讀取回應（採用 LSP Content-Length 框架）
- **AND** 將 `publishDiagnostics` 通知轉發給 Playground 的 Diagnostics 面板

#### Scenario: 補全與懸停

- **WHEN** 使用者輸入 `.` 或 `:` 觸發補全
- **THEN** `lsp-bridge.ts` 發送 `textDocument/completion` 並顯示補全清單
- **WHEN** 使用者懸停於識別字上
- **THEN** 發送 `textDocument/hover` 並顯示型別與文檔彈窗

## MODIFIED Requirements

### Requirement: 目標平台解析

`parseTargetPlatform` 函式 SHALL 在原有 linux/windows/macos 之外，識別 `wasm32-wasi` 並返回 `("wasi", "wasm32")`。`DetectTarget` 行為不變（仍返回宿主平台 triple）。

### Requirement: LLVM IR 目標三元組

`Generator.Generate` SHALL 根據 `SetTargetPlatform` 設定的目標，發射對應的 `target datalayout` 與 `target triple`：

- `wasi/wasm32` → datalayout `e-m:e-p:32:32-i64:64-n32:64-S128`，triple `wasm32-wasi`
- `darwin/arm64` → 維持現有 macOS arm64 設定（向後相容）
- `darwin/amd64`、`linux/amd64`、`linux/arm64`、`windows/amd64`、`windows/arm64` → 各自發射對應的 datalayout 與 triple

未設定目標時，回退到宿主平台（與現有行為一致）。

### Requirement: 平台宣告分派

`writeDeclarations`（`src/build/llvm/decl.go`）與所有 `runtime.GOOS == "darwin"/"windows"` 判斷 SHALL 改為使用 `g.targetGoos`（編譯目標），而非 `runtime.GOOS`（宿主）。對於 `wasi` 目標，僅發射 wasi-libc 支援的 POSIX 子集宣告。

### Requirement: 連結階段分派

`buildLLVMInternal` SHALL 在 `target` 包含 `wasm32-wasi` 時：

- 對 `clang`/`zig cc` 加上 `--target=wasm32-wasi --sysroot=$WASI_SYSROOT`（若 `$WASI_SYSROOT` 未設定則報錯並提示安裝方式）
- 跳過 `-lws2_32` 等 Windows 專屬連結
- 跳過 `linkLibs` 中 Nolang 不適用於 WASI 的函式庫
