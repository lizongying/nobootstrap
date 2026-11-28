# Tasks

- [x] Task 1: Parser 註冊 `name-platform` 內部名稱
  - [x] SubTask 1.1: 在 LetStatement / FunctionDefinition / StructDefinition / ExpressionStatement 增加 `PlatformKeys []string` 欄位（記錄 `#{platform}` 註解的 key，例如 `["win-arm64"]` 或 `["mac-amd64","mac-arm64"]`）
  - [x] SubTask 1.2: Parser 解析 `#{platform}` 註解時，將註解 key 寫入緊鄰宣告的 `PlatformKeys` 欄位（單行多平台 `#{mac-amd64, mac-arm64}` 全部寫入）
  - [x] SubTask 1.3: 在 Parser 提供輔助函式 `registeredName(stmt) string` — 回傳 `<name>-<platform>`（單平台）或原始 `<name>`（無平台註解）；多平台情境由 validator/build 各自處理
  - [x] SubTask 1.4: 確保 Formatter 輸出時使用原始 name（不帶後綴），保留 `#{platform}` 註解與源碼格式
- [x] Task 2: Validator 重名偵測豁免平台變體
  - [x] SubTask 2.1: 移除 `src/lsp/vet.go` 與 `src/build/transpiler.go` 中的 `llvm.FilterByPlatform(prog.Statements)` 前置呼叫
  - [x] SubTask 2.2: 修改 `ValidateDuplicateVars`（及相關函式）：當兩個同 name 宣告的 `PlatformKeys` 不交集時，視為不同符號（豁免）；當 `PlatformKeys` 完全相同時報「duplicate variable '<name>-<platform>'」
  - [x] SubTask 2.3: 確認其他驗證器（型別檢查、未定義變數等）仍能正確處理多平台變體（必要時依當前開發平台解析）
- [x] Task 3: Build 依 target platform 解析變體
  - [x] SubTask 3.1: 在 `src/build/llvm/generator.go` 新增 `resolveName(name, targetGoos, targetGoarch) string` 函式 — 依 target platform 回傳 `<name>-<platform>` 或 `<name>`（無對應變體時的 fallback）
  - [x] SubTask 3.2: `Generator` 內部符號表（`varTypes`、`funcRetTypes`、`structTypes` 等）查找改為先嚐試 `<name>-<target-platform>`，失敗再 fallback 到 `<name>`
  - [x] SubTask 3.3: 從 `BuildOptions.Target` / `DetectTarget()` 取得 target platform 並傳遞給 Generator（取代 `runtime.GOOS`/`runtime.GOARCH`）
  - [x] SubTask 3.4: 移除或重構 `matchesPlatform` / `FilterByPlatform` / `stmtAnnotations` / `platformKeys` — 改為新的 `resolveName` 機制
- [x] Task 4: LSP 依開發平台解析變體
  - [x] SubTask 4.1: `src/lsp/vet.go` 不再前置過濾；改用 `runtime.GOOS`/`runtime.GOARCH` 推導當前開發平台 key（例如 `mac-arm64`）
  - [x] SubTask 4.2: LSP 符號索引（documents/definitions/references）查找改為先嚐試 `<name>-<dev-platform>`，失敗再 fallback 到 `<name>`
  - [x] SubTask 4.3: Hover / Go-to-definition 跳轉到當前開發平台變體的定義位置
- [x] Task 5: 補充測試
  - [x] SubTask 5.1: `src/parser/parser_test.go` 新增 `TestPlatformSuffixRegistration`（涵蓋單平台、多平台、無平台三種情境）
  - [x] SubTask 5.2: 新增 validator 測試 — 多平台變體不衝突、同平台重複仍報錯
  - [x] SubTask 5.3: 新增 generator 測試 — target platform 解析到正確變體值、無對應變體時的 fallback 行為
- [x] Task 6: 端對端驗證
  - [x] SubTask 6.1: `make no` 與 `make lsp` 成功建構
  - [x] SubTask 6.2: `go test ./...` 全部通過（含舊測試無回歸）
  - [x] SubTask 6.3: macOS 開發環境下 `no vet src/std/fs.no` 無重複定義錯誤
  - [x] SubTask 6.4: 交叉編譯 `--target=x86_64-windows-gnu` 時，`O-EXCL` 解析為 Windows 變體（1024）
  - [x] SubTask 6.5: `make package` 成功打包 VSCode extension

# Task Dependencies

- Task 2 / Task 3 / Task 4 依賴 Task 1（Parser 提供 `PlatformKeys` 欄位）
- Task 5 依賴 Task 1-4 完成
- Task 6 依賴 Task 1-5 完成
