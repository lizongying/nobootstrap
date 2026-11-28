# 平台後綴名註冊機制 Spec

## Why

目前 `#{platform}` 註解透過 `FilterByPlatform` 在驗證前過濾掉非當前平台的敘述，存在兩個問題：
1. **重名偵測誤判**：當 `FilterByPlatform` 未被呼叫或被繞過時，多個 `O-EXCL = 1024`（不同 `#{platform}` 註解）會被誤判為重複定義。
2. **交叉編譯錯誤**：`FilterByPlatform` 使用 `runtime.GOOS`/`runtime.GOARCH`（編譯主機平台），而非 target triple 指定的目標平台。從 macOS 交叉編譯到 Windows 時，會錯誤地保留 macOS 變體、過濾掉 Windows 變體。

將 `#{platform}` 註解的宣告內部註冊為 `name-platform` 形式（例如 `O-EXCL` + `#{win-arm64}` → 內部 `O-EXCL-win-arm64`），可同時解決這兩個問題：變體名稱唯一不衝突，且編譯時可直接依目標平台查找對應變體。

## What Changes

- **Parser 內部註冊**：解析 `#{platform}` 註解 + 宣告時，將宣告的 name 內部註冊為 `<name>-<platform>`（例如 `O-EXCL` + `#{win-arm64}` → `O-EXCL-win-arm64`）。源碼語法不變，仍使用 `#{platform}` 註解。
- **重名偵測豁免**：多個 `<name>-<platform>` 變體（平台不同）不視為重複定義。
- **移除 FilterByPlatform 前置過濾**：validator/transpiler 不再於驗證前呼叫 `FilterByPlatform`；改為在符號查找時依目標平台解析。
- **Build 解析**：產生 LLVM IR 時，引用 `<name>` 時解析為 `<name>-<target-platform>`（依 `--target` 或 `runtime.GOOS`/`runtime.GOARCH`）。無對應平台變體時回退到無後綴的 `<name>`（平台通用宣告）。
- **LSP 解析**：LSP 預設使用當前開發平台（`runtime.GOOS`/`runtime.GOARCH`）的變體。
- **適用範圍**：所有支援 `#{platform}` 註解的宣告類型 — LetStatement（常數/變數）、FunctionDefinition、StructDefinition、ExpressionStatement。

## Impact

- Affected code:
  - `src/parser/parser.go` — 解析 `#{platform}` 註解時註冊 `name-platform`
  - `src/parser/ast.go` — LetStatement/FunctionDefinition/StructDefinition 的 Name 處理
  - `src/build/llvm/generator.go` — `matchesPlatform`/`FilterByPlatform`/`stmtAnnotations` 重構
  - `src/build/llvm/generator.go` — 變體解析邏輯（依 target platform）
  - `src/build/transpiler.go` — 移除 `FilterByPlatform` 前置呼叫；符號表查找改為依 target platform
  - `src/lsp/vet.go` — 移除 `FilterByPlatform` 前置呼叫；改用平台變體解析
  - `src/lsp/documents.go`/`src/lsp/definitions.go`/`src/lsp/references.go` — LSP 符號查找改為當前開發平台變體
  - `src/build/builder.go` — 傳遞 target platform 給 transpiler（已有 `DetectTarget()`/`BuildOptions.Target`）

## ADDED Requirements

### Requirement: 平台後綴名內部註冊

系統 SHALL 在解析 `#{platform}` 註解 + 宣告時，將該宣告的 name 內部註冊為 `<name>-<platform>` 形式。源碼語法不變。

#### Scenario: 單一平台註解的常數
- **WHEN** 源碼包含：
  ```
  #{win-arm64}
  O-EXCL = 1024
  ```
- **THEN** Parser 內部將此 LetStatement 的 name 註冊為 `O-EXCL-win-arm64`
- **AND** 該宣告攜帶平台元資料 `win-arm64`

#### Scenario: 多平台註解（單行）
- **WHEN** 源碼包含：
  ```
  #{mac-amd64, mac-arm64}
  O-EXCL = 2048
  ```
- **THEN** Parser 註冊兩個變體：`O-EXCL-mac-amd64` 與 `O-EXCL-mac-arm64`
- **AND** 兩者指向同一個 LetStatement 節點

#### Scenario: 函式定義的平台變體
- **WHEN** 源碼包含：
  ```
  #{win-amd64}
  open-dir = (path) { ... }
  ```
- **THEN** Parser 註冊 FunctionDefinition 的 name 為 `open-dir-win-amd64`

#### Scenario: 無平台註解的宣告
- **WHEN** 源碼包含 `O-RDONLY = 0`（無 `#{platform}` 註解）
- **THEN** Parser 註冊 name 為 `O-RDONLY`（無後綴，平台通用）

### Requirement: 重名偵測豁免平台變體

系統 SHALL 允許多個 `<name>-<platform>` 變體共存，不視為重複定義。

#### Scenario: 多平台常數不衝突
- **WHEN** 源碼包含：
  ```
  #{mac-amd64}
  O-EXCL = 2048
  #{mac-arm64}
  O-EXCL = 2048
  #{linux-amd64}
  O-EXCL = 128
  #{win-arm64}
  O-EXCL = 1024
  ```
- **THEN** Validator 不報「duplicate variable 'O-EXCL'」錯誤
- **AND** 符號表包含四個獨立條目：`O-EXCL-mac-amd64`、`O-EXCL-mac-arm64`、`O-EXCL-linux-amd64`、`O-EXCL-win-arm64`

#### Scenario: 同平台重複定義仍報錯
- **WHEN** 源碼包含兩個 `O-EXCL = 1024` 且皆有 `#{win-arm64}` 註解
- **THEN** Validator 報「duplicate variable 'O-EXCL-win-arm64'」錯誤

### Requirement: Build 依目標平台解析變體

系統 SHALL 在編譯時依 **target platform**（非編譯主機平台）解析 `<name>` 引用為 `<name>-<target-platform>`。

#### Scenario: 交叉編譯到 Windows
- **WHEN** 從 macOS 執行 `no build --target=x86_64-windows-gnu`
- **AND** 源碼引用 `O-EXCL`
- **THEN** 編譯器查找 `O-EXCL-win-amd64`（target platform = windows/amd64）
- **AND** 使用 Windows 變體的值（1024），而非 macOS 變體（2048）

#### Scenario: 無對應平台變體回退
- **WHEN** 源碼引用 `O-RDONLY`（無 `#{platform}` 註解的通用宣告）
- **THEN** 編譯器直接使用 `O-RDONLY`（無後綴）

#### Scenario: 目標平台未定義該常數
- **WHEN** 源碼引用 `O-EXCL`，但僅定義了 `O-EXCL-mac-amd64`，目標平台為 `win-arm64`
- **THEN** 編譯器報「undefined variable 'O-EXCL' for target platform 'win-arm64'」

### Requirement: LSP 預設使用開發平台變體

系統 SHALL 讓 LSP 在符號查找時預設使用當前開發平台（`runtime.GOOS`/`runtime.GOARCH`）的變體。

#### Scenario: Hover 顯示當前平台變體
- **WHEN** 使用者在 macOS ARM64 上 hover `O-EXCL`
- **THEN** LSP 顯示 `O-EXCL-mac-arm64` 的定義（值 2048）

#### Scenario: Go-to-definition 跳轉到當前平台變體
- **WHEN** 使用者在 macOS AMD64 上對 `O-EXCL` 執行 go-to-definition
- **THEN** 跳轉到 `#{mac-amd64}\nO-EXCL = 2048` 的位置

#### Scenario: 跨平台變體可見性
- **WHEN** LSP 載入含多平台變體的檔案
- **THEN** 所有變體（`O-EXCL-mac-amd64`、`O-EXCL-win-arm64` 等）皆在符號索引中
- **AND** 不報「duplicate definition」錯誤

## MODIFIED Requirements

### Requirement: FilterByPlatform 行為

**原行為**：`FilterByPlatform` 在驗證前移除非當前平台的敘述（使用 `runtime.GOOS`）。

**新行為**：`FilterByPlatform` 不再被前置呼叫。所有平台變體保留在 AST 中（以 `name-platform` 形式）。平台選擇推遲到符號查找時，依 target platform（build）或 dev platform（LSP）解析。

### Requirement: 平台註解語法

**原行為**：`#{platform}` 註解附加到緊鄰的宣告，由 `matchesPlatform` 在編譯時過濾。

**新行為**：`#{platform}` 註解附加到緊鄰的宣告，由 Parser 轉換為內部 `name-platform` 註冊。源碼語法完全不變。
