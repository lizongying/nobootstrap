# Checklist

## Parser

- [x] `LetStatement` / `FunctionDefinition` / `StructDefinition` / `ExpressionStatement` 攜帶 `PlatformKeys []string` 欄位
- [x] 單平台註解 `#{win-arm64}` 正確寫入 `PlatformKeys = ["win-arm64"]`
- [x] 多平台註解 `#{mac-amd64, mac-arm64}` 正確寫入 `PlatformKeys = ["mac-amd64","mac-arm64"]`
- [x] 無平台註解的宣告 `PlatformKeys` 為空（或 nil）
- [x] Formatter 輸出仍保留 `#{platform}` 註解與原始 name（不洩漏內部後綴）

## Validator

- [x] `src/lsp/vet.go` 不再呼叫 `llvm.FilterByPlatform`
- [x] `src/build/transpiler.go` 不再呼叫 `llvm.FilterByPlatform`
- [x] 多平台變體（不同 `PlatformKeys`）不觸發「duplicate variable」錯誤
- [x] 同平台重複定義仍報「duplicate variable '<name>-<platform>'」
- [x] 型別檢查 / 未定義變數檢查能正確處理多平台變體

## Build

- [x] Generator 提供 `resolveName(name, goos, goarch)` 函式
- [x] 符號表查找先嚐試 `<name>-<target-platform>`，失敗 fallback 到 `<name>`
- [x] target platform 來源為 `BuildOptions.Target` / `DetectTarget()`，非 `runtime.GOOS`
- [x] `matchesPlatform` / `FilterByPlatform` / `stmtAnnotations` / `platformKeys` 已重構或移除
- [x] 交叉編譯 `--target=x86_64-windows-gnu` 時 `O-EXCL` 解析為 1024（Windows 變體）

## LSP

- [x] `src/lsp/vet.go` 不再前置過濾
- [x] LSP 符號查找使用當前開發平台變體（`runtime.GOOS`/`runtime.GOARCH`）
- [x] Hover 顯示當前開發平台變體的定義
- [x] Go-to-definition 跳轉到當前開發平台變體位置
- [x] 多平台變體檔案載入時不報「duplicate definition」

## 測試

- [x] `TestPlatformSuffixRegistration` 涵蓋單平台、多平台、無平台三種情境
- [x] Validator 測試涵蓋多平台變體不衝突 + 同平台重複報錯
- [x] Generator 測試涵蓋 target platform 解析 + fallback 行為

## 端對端驗證

- [x] `make no` 成功
- [x] `make lsp` 成功
- [x] `go test ./...` 全部通過（無回歸）
- [x] macOS 開發環境下 `no vet src/std/fs.no` 無重複定義錯誤
- [x] 交叉編譯 `--target=x86_64-windows-gnu` 正確解析 Windows 變體
- [x] `make package` 成功打包 VSCode extension
