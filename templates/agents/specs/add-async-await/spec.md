# Async/Await (run/awy) Spec

## Why
Nolang 需要異步並發能力來處理網路請求、檔案 IO 等場景。透過 `run`/`awy` 關鍵字和 `-async` 命名約定，提供基於 pthread 的輕量級異步機制，無需引入 `async`/`await`/`spawn` 等傳統關鍵字。

## What Changes
- 新增 `run` 關鍵字：啟動異步函數調用，返回 `task` 類型控制代碼
- 新增 `awy` 關鍵字：等待異步任務完成並獲取結果
- 新增 `task` 內建類型：`{ i64 thread-id, i8* result-ptr }`
- 異步函數命名約定：函數名必須以 `-async` 結尾（如 `fetch-async`）
- 預設連結 `pthread` 庫
- `no vet` 對 `run` 調用非 `-async` 結尾的函數發出警告

## Impact
- Affected code:
  - `src/lexer/token.go` — 新增 `RUN`、`AWY` token 類型
  - `src/lexer/lexer.go` — 註冊 `run`、`awy` 關鍵字
  - `src/parser/ast.go` — 新增 `RunExpression`、`AwaitExpression` AST 節點
  - `src/parser/parser.go` — 解析 `run`/`awy` 前綴表達式
  - `src/build/llvm/generator.go` — 新增 `taskResultTypes` 映射、`%task` 類型定義
  - `src/build/llvm/expr.go` — 生成 `run`/`awy` 的 LLVM IR
  - `src/build/llvm/decl.go` — 聲明 `pthread_create`、`pthread_join`
  - `src/build/builder.go` — 預設連結 `pthread`
  - `src/fmt/formatter.go` — 格式化 `run`/`awy` 表達式
  - `src/lsp/semantic.go` — 語義高亮支援

## ADDED Requirements

### Requirement: run 表達式
`run` 關鍵字啟動異步函數調用，在獨立線程中執行，返回 `task` 控制代碼。

#### Scenario: 基本異步調用
- **WHEN** 用戶編寫 `h = run fetch-async(url)`
- **THEN** 編譯器生成 pthread 線程，在後台執行 `fetch-async(url)`，`h` 的類型為 `task`

#### Scenario: 方法異步調用
- **WHEN** 用戶編寫 `h = run conn.query-async(sql)`
- **THEN** 編譯器生成 pthread 線程，在後台執行方法調用

#### Scenario: 內聯等待
- **WHEN** 用戶編寫 `result = awy run fetch-async(url)`
- **THEN** 啟動異步任務後立即等待完成，等同同步調用但使用線程隔離

### Requirement: awy 表達式
`awy` 關鍵字等待異步任務完成並獲取結果。

#### Scenario: 等待單個任務
- **WHEN** 用戶編寫 `result = awy h`
- **THEN** 阻塞當前線程直到任務 `h` 完成，返回結果

#### Scenario: 並發多個任務
- **WHEN** 用戶編寫
  ```
  h1 = run fetch-async(url1)
  h2 = run fetch-async(url2)
  r1 = awy h1
  r2 = awy h2
  ```
- **THEN** 兩個任務並發執行，`awy` 依次等待各自完成

### Requirement: task 內建類型
`task` 是內建結構類型，用於跟蹤異步任務。

#### Scenario: 類型推導
- **WHEN** 變數被賦值為 `run` 表達式的結果
- **THEN** 變數類型自動推導為 `task`，無需顯式聲明

#### Scenario: 不可顯式構造
- **WHEN** 用戶嘗試顯式構造 `task` 值（如 `t = task{}`）
- **THEN** 編譯器報錯，`task` 只能由 `run` 表達式產生

### Requirement: -async 命名約定
異步函數的名稱必須以 `-async` 結尾。

#### Scenario: 合規命名
- **WHEN** 函數名為 `fetch-async`、`query-async`
- **THEN** 可以被 `run` 調用，無警告

#### Scenario: 不合規命名警告
- **WHEN** `run` 調用的函數名不以 `-async` 結尾
- **THEN** `no vet` 發出警告（不阻止編譯）

### Requirement: pthread 連結
編譯器預設連結 pthread 庫。

#### Scenario: 自動連結
- **WHEN** 使用 `no run` 或 `no build` 編譯任何程式
- **THEN** 自動連結 `-lpthread`，無需用戶在 `package.jsonc` 中手動配置
