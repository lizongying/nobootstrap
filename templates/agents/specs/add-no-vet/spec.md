# `no vet` 語法驗證命令 Spec

## Why
目前 nolang 沒有獨立的語法/語義驗證命令。開發者必須透過 `no build` 或 `no run` 才能發現語法錯誤，但這些命令會完整編譯並產生二進制檔案，速度較慢且不需要。`no vet` 提供快速的前端驗證（解析 + 型別檢查），不產生 LLVM IR 或二進制。

## What Changes
- 在 `src/cmd/no/main.go` 新增 `vet` 子命令
- 在 `src/build/builder.go` 新增 `VetFile` 函數，執行解析 + 編譯（不含 LLVM 程式碼產生）
- 支援單檔案與目錄模式（目錄模式需有 `package.jsonc` 或 `main.no`）
- 更新 `printUsage()` 說明文件

## Impact
- Affected specs: 無（新增功能）
- Affected code:
  - `src/cmd/no/main.go` — 新增 `vetCommand` 函數與 switch case
  - `src/build/builder.go` — 新增 `VetFile` 函數

## ADDED Requirements

### Requirement: `no vet` 命令
系統 SHALL 提供 `no vet` 子命令，對 nolang 原始碼進行語法與語義驗證，不產生任何編譯產物。

#### Scenario: 驗證單檔案成功
- **WHEN** 使用者執行 `no vet main.no` 且檔案語法正確
- **THEN** 輸出無錯誤，exit code 為 0

#### Scenario: 驗證單檔案失敗
- **WHEN** 使用者執行 `no vet main.no` 且檔案有語法/語義錯誤
- **THEN** 輸出錯誤訊息至 stderr，exit code 為 1

#### Scenario: 驗證目錄
- **WHEN** 使用者執行 `no vet` 或 `no vet src/`
- **THEN** 載入 `package.jsonc`（若有），以 `main.no` 為入口進行驗證

#### Scenario: 不產生編譯產物
- **WHEN** 使用者執行 `no vet main.no`
- **THEN** 不產生 `.ll`、`.s`、二進制或 `dist/` 目錄

## MODIFIED Requirements
### Requirement: printUsage 幫助文字
在 `printUsage()` 中新增 `no vet` 的說明段落，包含用法與範例。
