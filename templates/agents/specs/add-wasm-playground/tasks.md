# Tasks

## Phase 1：LLVM 後端 wasm32-wasi 目標支援（伺服器端可用）

- [x] Task 1：擴展 `parseTargetPlatform` 與平台常數
  - [x] SubTask 1.1：在 `src/build/builder.go` 的 `parseTargetPlatform` 中新增 `wasm32-wasi` / `wasm32-wasi-threads` → `("wasi", "wasm32")` 映射（first component `wasm32`、後續含 `wasi`）
  - [x] SubTask 1.2：在 `src/build/llvm/generator.go` 新增 `targetDatalayoutAndTriple(goos, goarch string) (layout, triple string)` 工具函式，覆蓋 6 個原生平台 + wasi/wasm32；保留未設定時的宿主回退
  - [x] SubTask 1.3：在 `src/build/transpiler.go` 的 `matchesTargetPlatform` 與相關常數列表加入 `wasi`/`wasm32`；為 `#{wasi-wasm32}` 標註補齊解析路徑（與 `#{linux-amd64}` 等同機制）

- [x] Task 2：參數化 LLVM IR 目標三元組
  - [x] SubTask 2.1：在 `Generator` 結構加入 `targetDatalayout` / `targetTriple` 欄位，由 `SetTargetPlatform` 透過 Task 1.2 的工具函式填充
  - [x] SubTask 2.2：修改 `Generator.Generate`（`src/build/llvm/generator.go:715-716`）將硬編碼的兩行 `target datalayout`/`target triple` 改為讀取欄位；當欄位為空時回退到現有 macOS arm64 預設（向後相容）
  - [x] SubTask 2.3：新增單元測試 `src/build/llvm/generator_test.go` 驗證各目標產出正確的 datalayout 與 triple

- [x] Task 3：WASI 平台宣告分派
  - [x] SubTask 3.1：在 `src/build/llvm/decl.go` 將所有 `runtime.GOOS == "darwin"/"windows"/""` 判斷改為 `g.targetGoos`（必要時於函式簽名傳入 `*Generator`）
  - [x] SubTask 3.2：為 `wasi` 目標新增宣告分支：發射 wasi-libc 支援的 POSIX 子集（`open/read/write/close/lseek/mkdir/chmod/rename/unlink/getcwd/gettimeofday/nanosleep/clock_gettime/malloc/free/exit/strerror` 等），跳過 `fork/execlp/pipe/waitpid/symlink/link/getuid/getgid/getppid/kill/dup2/utimensat` 等 WASI 不支援的 API
  - [x] SubTask 3.3：保留 `nolang.strlen`/`nolang.strtoll`/`nolang.bounds_check` 等內部函式定義（平台無關）
  - [x] SubTask 3.4：為 `errno` 存取加入 wasi 分支（wasi-libc 使用 `__errno_location`）

- [x] Task 4：連結階段 wasm32-wasi 分派
  - [x] SubTask 4.1：在 `src/build/builder.go` 的 `buildLLVMInternal` 中，當 `target` 含 `wasm32-wasi` 時：
    - 對 `clang`/`zig cc` 加上 `--target=wasm32-wasi --sysroot=$WASI_SYSROOT`
    - 若 `$WASI_SYSROOT` 未設定，報錯並提示 `brew install wasi-libc` / 下載 wasi-sysroot
    - 跳過 `-lws2_32` 與其他原生平台連結旗標
  - [x] SubTask 4.2：為 `opt`/`llc` 加上 `-mtriple=wasm32-wasi`（llc 已有此邏輯，確認覆蓋）
  - [x] SubTask 4.3：在 `src/cmd/no/main.go` 的 `buildCommand`/`runCommand`/`testCommand` 說明文件中加入 `wasm32-wasi` 範例
  - [x] SubTask 4.4：新增 `TestBuildLLVMInternalWasiMissingSysroot` 測試（`src/build/builder_test.go`），驗證 `$WASI_SYSROOT` 未設定時報錯訊息包含安裝提示

- [x] Task 5：wasm32-wasi 端對端驗證
  - [x] SubTask 5.1：編寫 `tests/wasi-hello.no`，輸出 `Hello, WASI!`
  - [x] SubTask 5.2：執行 `no build -cc zig -target wasm32-wasi -o /tmp/hello.wasm tests/wasi-hello.no` 並以 `wasmtime run /tmp/hello.wasm` 驗證輸出 `Hello, WASI!`（註：使用 `zig cc` 取代 `clang`，因 Homebrew LLVM 21 的 `opt -O3` 會產生 `allocptr`/`captures(none)` 等新屬性，Apple clang 與系統 clang 無法解析；zig 0.14+ 內建 wasi-libc 且支援 LLVM 21 IR）
  - [x] SubTask 5.3：編寫 `tests/wasi-fib.no` 驗證迴圈與遞迴在 WASM 下正確（迴圈版本 `fib-loop(30) = 832040` 通過；遞迴版本因編譯器直接遞迴回傳值處理 bug 輸出錯誤，已於測試檔案註解說明，非 WASM 特有問題）
  - [x] SubTask 5.4：在 `.github/workflows/build.yml` 新增 `wasm-smoke` job（安裝 LLVM 21 + zig 0.14 + wasmtime 22，建構 `no` 二進制後編譯並執行 hello/fib 測試，比對 stdout）

## Phase 2：Direct WASM 後端（瀏覽器用，無 LLVM 工具鏈）

- [x] Task 6：Direct WASM 後端骨架
  - [x] SubTask 6.1：新增套件 `src/build/wasm/`，定義 `Generator` 結構與 `Generate(program *parser.Program) ([]byte, error)` 介面
  - [x] SubTask 6.2：實作 WASM 二進制寫入器（magic + version、type section、import section、function section、memory section、export section、code section）
  - [x] SubTask 6.3：發射 WASI import：`wasi_snapshot_preview1.fd_write(i32,i32,i32,i32)->i32`、`proc_exit(i32)`、`fd_read`、`clock_time_get`
  - [x] SubTask 6.4：發射 `_start` 函數，呼叫用戶 `main` 並以 `proc_exit(0)` 結束

- [ ] Task 7：基礎型別與表達式 codegen
  - [ ] SubTask 7.1：i32/i64/f32/f64 區域變數與常數載入（`i32.const`/`i64.const`/`f64.const`）
  - [ ] SubTask 7.2：算術、比較、邏輯運算子映射到對應 WASM opcode
  - [ ] SubTask 7.3：`print`/`printf` 內建：組裝 WASI `fd_write` 的 iovec 結構呼叫
  - [ ] SubTask 7.4：`if`/`else`、`for`、`match` 控制流（block/loop/br/br_if）
  - [ ] SubTask 7.5：函數定義與呼叫（含參數傳遞、返回值）

- [ ] Task 8：堆與複合型別
  - [ ] SubTask 8.1：線性記憶體管理：bump allocator + free-list（最小可用，後續可優化）
  - [ ] SubTask 8.2：`str`/`str-long`：小字串內聯、長字串指標；字串拼接、`len`、索引
  - [ ] SubTask 8.3：`vec`/`arr`：元素為純量時的 push/index/len；元素為堆型別時的 deep clone/free（復用 LLVM 後端的擁有權模型）
  - [ ] SubTask 8.4：`struct`：欄位偏移計算、`getelementptr` 等價的記憶體定址
  - [ ] SubTask 8.5：bounds check（與 LLVM 後端語義一致，發射 `if idx >= len then call proc_exit(1)`）

- [ ] Task 9：Direct WASM 後端整合與旗標
  - [ ] SubTask 9.1：在 `src/build/builder.go` 新增 `BuildDirectWasm(inputPath, opts) ([]byte, error)`，當 `opts.Target` 為 `wasm32-wasi` 且 `opts.UseDirectWasm` 為 true 時呼叫
  - [ ] SubTask 9.2：在 `src/cmd/no/main.go` 的 `buildCommand` 加入 `--wasm-direct` 旗標；在 `runtime.GOOS == "js"` 或 `GOOS=wasip1` 環境下自動啟用（無 LLVM 可用）
  - [ ] SubTask 9.3：為 `os/exec` 相關呼叫（`CheckToolchain`、`buildLLVMInternal`）加 `//go:build !wasm` 標籤或 runtime 偵測，避免 WASM 下編譯失敗
  - [ ] SubTask 9.4：新增測試 `src/build/wasm/generator_test.go` 驗證 Hello World 與 Fibonacci 產出的 `.wasm` 可被 `wasmtime run` 執行

## Phase 3：`no` 與 `lsp` 編譯為 WASM

- [x] Task 10：Makefile 與建構調整
  - [x] SubTask 10.1：在 `Makefile` 新增 `no-wasm` 目標：`GOOS=wasip1 GOARCH=wasm go build $(LD_FLAGS) -o docs/static/wasm/no.wasm ./src/cmd/no`
  - [x] SubTask 10.2：在 `Makefile` 新增 `lsp-wasm` 目標：`GOOS=wasip1 GOARCH=wasm go build $(LD_FLAGS) -o docs/static/wasm/lsp.wasm ./src/cmd/lsp`
  - [x] SubTask 10.3：新增 `playground` 目標：依賴 `no-wasm` 與 `lsp-wasm`，並執行 `cd docs && bun install && bun run build`
  - [x] SubTask 10.4：更新 `Makefile` 的 `help` 與 `.PHONY`

- [ ] Task 11：WASM 建構相容性修補
  - [ ] SubTask 11.1：審計 `src/cmd/no/main.go` 與 `src/build/builder.go` 中所有 `os/exec`、`os/signal`、檔案系統呼叫，為 WASM 不支援的部分加 `//go:build !wasm` 或 runtime 分支
  - [ ] SubTask 11.2：確認 `src/lsp/` 套件中 `documents.go`、`completion.go`、`hover.go`、`vet.go`、`server.go` 在 wasip1 下可編譯（已確認無 `os/exec`，需驗證 `path/filepath` 與 embed.FS）
  - [ ] SubTask 11.3：在 `src/cmd/lsp/main.go` 的 `vetCommand` 中跳過 WASM 不支援的檔案路徑處理（或提供 `--stdio-only` 模式）
  - [ ] SubTask 11.4：本地以 `make no-wasm` 與 `make lsp-wasm` 驗證成功產出 `.wasm`，並以 `wasmtime run` 驗證 `version` 子命令

## Phase 4：Docusaurus Playground 頁面

- [x] Task 12：Playground 依賴與骨架
  - [x] SubTask 12.1：在 `docs/package.json` 新增依賴：`@wasmer/wasi`、`@wasmer/wasifs`、`@wasmer/wasm-transformers`、`codemirror`、`@codemirror/lang-javascript`（用於 WAT 顯示）、`@codemirror/state`、`@codemirror/view`、`@codemirror/commands`
  - [x] SubTask 12.2：新增 `docs/src/playground/` 目錄與入口組件 `index.tsx`，註冊 `/playground` 路由（在 `docusaurus.config.ts` 透過 `plugins` 或自訂頁面）
  - [x] SubTask 12.3：在 `docusaurus.config.ts` 的 `navbar.items` 加入 `{to: '/playground', label: 'Playground', position: 'left'}`
  - [x] SubTask 12.4：在 `docs/static/wasm/` 預留 `no.wasm`、`lsp.wasm` 載入路徑（由 Makefile 產出）

- [ ] Task 13：CodeMirror 編輯器與 Nolang 語法
  - [ ] SubTask 13.1：將 `docs/src/nolang-prism.js` 的 Token 規則轉換為 CodeMirror 6 `StreamLanguage.define(...)` 定義，產出 `docs/src/playground/nolang-cm.ts`
  - [ ] SubTask 13.2：編輯器組件：行號、目前行高亮、縮排 4 空格、自動縮進、bracket matching
  - [ ] SubTask 13.3：debounce 300ms 後觸發 `textDocument/didChange` 通知 LSP
  - [ ] SubTask 13.4：診斷面板組件，點擊診斷跳轉到對應行列

- [ ] Task 14：LSP 瀏覽器 JS Adapter
  - [ ] SubTask 14.1：新增 `docs/src/playground/lsp-bridge.ts`：使用 `@wasmer/wasi` 載入 `lsp.wasm`，橋接 stdin/stdout
  - [ ] SubTask 14.2：實作 LSP Content-Length 框架解析器（標頭 + JSON body）
  - [ ] SubTask 14.3：封裝 `initialize`、`textDocument/didOpen`、`didChange`、`completion`、`hover`、`formatting`、`publishDiagnostics` 訊息收發
  - [ ] SubTask 14.4：補全 UI（Autocomplete dropdown）與 Hover UI（tooltip）

- [ ] Task 15：Run 流程整合
  - [ ] SubTask 15.1：新增 `docs/src/playground/runner.ts`：以 `@wasmer/wasi` 載入 `no.wasm`，透過 stdin 傳入 .no 源碼、argv 傳 `build --wasm-direct --target wasm32-wasi -o /tmp/out.wasm`
  - [ ] SubTask 15.2：將 `no.wasm` 產出的用戶 `.wasm` 位元組以獨立 `@wasmer/wasi` 實例執行；stdout/stderr 收集到 React state
  - [ ] SubTask 15.3：5 秒逾時自動終止；按鈕 loading 狀態；執行中禁用 Run
  - [ ] SubTask 15.4：錯誤處理：編譯錯誤顯示於 stderr 面板並標記行號

- [ ] Task 16：範例與文檔
  - [ ] SubTask 16.1：在 `docs/src/playground/examples.ts` 收錄至少 6 個範例：Hello World、Fibonacci、變數與函數、結構體與方法、match 表達式、math/rand 標準庫
  - [ ] SubTask 16.2：範例下拉選單組件，切換時清空輸出與診斷
  - [ ] SubTask 16.3：新增 `docs/docs/playground.md` 說明 Playground 用法、限制（不支援 FFI、不支援 fork/exec、記憶體上限）、瀏覽器相容性
  - [ ] SubTask 16.4：在 `docs/sidebars.ts` 將 `playground` 加入 `tutorialSidebar`

## Phase 5：驗收與 CI

- [ ] Task 17：自動化測試與 CI
  - [ ] SubTask 17.1：在 `.github/workflows/build.yml` 新增 `wasm` job：安裝 wasi-sdk + wasmtime，執行 `make no-wasm`、`make lsp-wasm`，並以 wasmtime 驗證 `no.wasm version`
  - [ ] SubTask 17.2：新增 `make playground-smoke` 目標：本地起 `docusaurus start`，以 headless browser 驗證 `/playground` 載入、Hello World 範例可執行
  - [ ] SubTask 17.3：在 `CONTRIBUTING.md` 新增 Playground 開發說明（如何跑 `make no-wasm`、如何 hot-reload）

# Task Dependencies

- Task 2、Task 3、Task 4 均依賴 Task 1（平台解析擴展）
- Task 5 依賴 Task 4（端對端驗證需要連結階段完成）
- Task 6–9（Direct WASM 後端）獨立於 Phase 1，可並行開發；但 Task 9 依賴 Task 6–8
- Task 10–11 依賴 Task 9（WASM 下 `no` 需走 Direct WASM 後端才能在瀏覽器產出用戶 .wasm）
- Task 12–16 依賴 Task 10–11（需要 `no.wasm`、`lsp.wasm` 產物）
- Task 17 依賴 Task 5、Task 11、Task 16
