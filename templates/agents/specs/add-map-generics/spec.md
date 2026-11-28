# Map 泛型支持 Spec

## Why

`src/std/map/map.no` 目前以三份手寫的具體實作（`hashmap-str-i64`、`hashmap-i64-i64`、`hashmap-str-str`）提供映射容器。每份實作的 struct 定義與方法邏輯幾乎完全相同，僅鍵/值型別不同。這導致：

1. **無法支援任意 K/V 組合**：使用者寫 `m [i32]str` 或 `m [str]bool` 時，因 `hashmap-i32-str`、`hashmap-str-bool` 未定義而編譯失敗
2. **大量重複程式碼**：三份實作共 ~540 行，struct 欄位與方法邏輯重複，維護困難
3. **擴充新組合需手動抄寫**：每新增一種 K/V 組合需複製貼上整份實作並逐一改型別

Nolang 已具備 `[n]t.method` 泛型方法單態化機制（`monomorphizeGenerics` + `cloneAndSubstitute`）與 union 型別單態化（`monomorphizeUnions`），但缺少**泛型 struct 模板**能力。本 Spec 擴展轉譯器，支援以 `#{generic=[K,V]}` 註解標記的泛型 struct 模板，並以 map.no 為首個應用案例。

## What Changes

- **新增泛型 struct 模板機制**：以 `#{generic=[K,V]}` 註解標記 struct 定義與方法，宣告型別參數 K、V
- **新增轉譯器 pass `monomorphizeGenericStructs`**：
  - 掃描程式中所有 `MapType` 節點，收集使用的 (K, V) 組合
  - 依鍵型別分類（str / int / bool）選取對應模板
  - 透過 `cloneAndSubstitute` 生成具體 `hashmap-K-V` struct 定義與方法
  - 生成結果附加至 `program.Statements`，由既有 codegen 接手
- **重寫 `src/std/map/map.no`**：以泛型模板取代三份具體實作
  - `hashmap-str-tmpl` 模板（`#{generic=[V]}`）— str 鍵，FNV-1a 雜湊
  - `hashmap-int-tmpl` 模板（`#{generic=[K,V]}`）— 整數鍵，模數雜湊
  - `hashmap-bool-tmpl` 模板（`#{generic=[V]}`）— bool 鍵，直接索引
- **鍵型別分類規則**（轉譯器內建）：
  - `str` → str 模板
  - `i8|i16|i32|i64|u8|u16|u32|u64` → int 模板
  - `bool` → bool 模板
- **生成命名規則**：模板 `hashmap-{category}-tmpl` + 具體型別 (K, V) → 生成 `hashmap-{K}-{V}`（與既有 `MapType.LLVMName()` 一致）
- **向後相容**：生成的 struct 名稱（`hashmap-str-i64` 等）與既有 codegen 預期完全一致，無需修改 codegen

### BREAKING
- `map.no` 中三個具體 struct（`hashmap-str-i64`、`hashmap-i64-i64`、`hashmap-str-str`）改為由模板生成，原始定義移除
- 若有外部 .no 檔案直接以 `hashmap-str-i64{}` 字面量宣告（而非 `m [str]i64` 語法），需確認該 (K,V) 組合在程式中有被 `MapType` 引用才會生成對應 struct；未引用則需改用 `m [str]i64` 語法

## Impact

- **Affected specs**：
  - `add-map-keyword`（Task 14「提供型別特化版本」由本 Spec 實現）
- **Affected code**：
  - `src/std/map/map.no`（重寫為泛型模板，取代三份具體實作）
  - `src/build/transpiler.go`（新增 `monomorphizeGenericStructs` pass、`collectMapTypeUsages`、`specializeGenericStruct` 函式；在 `monomorphizeGenerics` 之後呼叫）
  - `src/parser/ast.go`（`StructDefinition` 需能攜帶 generic params 註解；可能新增 `GenericParams` 欄位或從註解提取）
  - `src/parser/parser.go`（解析 `#{generic=[K,V]}` 註解並附加至 StructDefinition / LetStatement 方法定義）
- **不受影響**：
  - `src/build/llvm/types.go`（`mapToLLVMType` 已支援 `hashmap-K-V` → `%hashmap-K-V`）
  - `src/build/llvm/stmt.go`（MapType 變數宣告已使用 `LLVMName()`）
  - `src/build/llvm/generator.go`（`collectStructTypeFields` 會自動收集生成出的 struct）
  - `src/build/llvm/expr.go`（MapLiteral codegen 已生成 `init` + `put` 呼叫）

## ADDED Requirements

### Requirement: 泛型 Struct 模板宣告

系統 SHALL 支援以 `#{generic=[K,V]}` 註解標記 struct 定義為泛型模板，其中 K、V 為型別參數，可在 struct 欄位型別與方法簽名中使用。

#### Scenario: 泛型 struct 定義
- **WHEN** 使用者寫
  ```
  #{generic=[K,V]}
  hashmap-int-tmpl {
      cap i64
      keys [256]K
      vals [256]V
      occ [256]i64
      size i64
  }
  ```
- **THEN** 解析器將 `generic=[K,V]` 附加至該 `StructDefinition`，標記 K、V 為型別參數

#### Scenario: 泛型方法定義
- **WHEN** 使用者寫
  ```
  #{generic=[K,V]}
  hashmap-int-tmpl.put = (key K, val V, is-new i64) { ... }
  ```
- **THEN** 解析器將 `generic=[K,V]` 附加至該方法定義（LetStatement），方法體內 K、V 可作為型別使用

### Requirement: MapType 使用收集

轉譯器 SHALL 掃描整個程式的所有 `MapType` 節點，收集所有使用到的 (K, V) 型別組合，作為泛型特化的依據。

#### Scenario: 收集多種組合
- **WHEN** 程式包含 `m1 [str]i64`、`m2 [i64]bool`、`m3 [str]str`
- **THEN** 收集結果為 `{(str, i64), (i64, bool), (str, str)}`

#### Scenario: 變數宣告與函式參數
- **WHEN** MapType 出現在變數宣告、函式參數、函式回傳值、struct 欄位
- **THEN** 所有位置均被掃描收集

### Requirement: 鍵型別分類與模板選取

轉譯器 SHALL 依鍵型別將 MapType 分類，選取對應的泛型模板進行特化。

#### Scenario: 字串鍵
- **WHEN** MapType 鍵型別為 `str`
- **THEN** 選取 `hashmap-str-tmpl` 模板（`#{generic=[V]}`），以 V=值型別 進行特化

#### Scenario: 整數鍵
- **WHEN** MapType 鍵型別為 `i8`/`i16`/`i32`/`i64`/`u8`/`u16`/`u32`/`u64`
- **THEN** 選取 `hashmap-int-tmpl` 模板（`#{generic=[K,V]}`），以 K=鍵型別、V=值型別 進行特化

#### Scenario: 布林鍵
- **WHEN** MapType 鍵型別為 `bool`
- **THEN** 選取 `hashmap-bool-tmpl` 模板（`#{generic=[V]}`），以 V=值型別 進行特化

#### Scenario: 不支援的鍵型別
- **WHEN** MapType 鍵型別不屬於 str/int/bool（如自訂 struct 作為鍵）
- **THEN** 編譯錯誤，提示僅支援 str/int/bool 作為 map 鍵

### Requirement: 泛型 Struct 特化生成

轉譯器 SHALL 對每個收集到的 (K, V) 組合，從對應模板生成具體 struct 定義與所有方法，命名為 `hashmap-{K}-{V}`。

#### Scenario: 生成 struct 定義
- **WHEN** 收集到 (str, i64) 組合
- **THEN** 生成
  ```
  hashmap-str-i64 {
      cap i64
      keys [256]str
      vals [256]i64
      occ [256]i64
      size i64
  }
  ```
  並附加至 `program.Statements`

#### Scenario: 生成方法
- **WHEN** 收集到 (str, i64) 組合
- **THEN** 生成 `hashmap-str-i64.init`、`hashmap-str-i64.put`、`hashmap-str-i64.get`、`hashmap-str-i64.contains`、`hashmap-str-i64.remove`、`hashmap-str-i64.clear`、`hashmap-str-i64.len`、`hashmap-str-i64.is-empty`、`hashmap-str-i64.for-each`，方法簽名與方法體中的 K、V 均替換為具體型別

#### Scenario: 去重
- **WHEN** 程式中多處使用 `[str]i64`
- **THEN** 僅生成一份 `hashmap-str-i64` struct 與方法，不重複生成

#### Scenario: 方法體型別替換
- **WHEN** 模板方法 `hashmap-int-tmpl.put = (key K, val V, is-new i64)` 特化為 (i64, bool)
- **THEN** 生成 `hashmap-i64-bool.put = (key i64, val bool, is-new i64)`，方法體內所有 K→i64、V→bool

### Requirement: map.no 泛型模板重寫

`src/std/map/map.no` SHALL 以泛型模板取代三份具體實作，提供 str/int/bool 三類鍵的模板。

#### Scenario: str 鍵模板
- **WHEN** 查看 map.no
- **THEN** 存在 `hashmap-str-tmpl` struct（`#{generic=[V]}`），欄位 `keys [256]str`、`vals [256]V`，方法使用 FNV-1a 雜湊與 str-eq 比較

#### Scenario: int 鍵模板
- **WHEN** 查看 map.no
- **THEN** 存在 `hashmap-int-tmpl` struct（`#{generic=[K,V]}`），欄位 `keys [256]K`、`vals [256]V`，方法使用模數雜湊與 `==` 比較

#### Scenario: bool 鍵模板
- **WHEN** 查看 map.no
- **THEN** 存在 `hashmap-bool-tmpl` struct（`#{generic=[V]}`），欄位 `keys [2]bool`、`vals [2]V`，方法使用直接 0/1 索引

#### Scenario: 既有組合向後相容
- **WHEN** 程式使用 `m [str]i64`、`m [i64]i64`、`m [str]str`
- **THEN** 生成的 `hashmap-str-i64`、`hashmap-i64-i64`、`hashmap-str-str` 行為與舊版手寫實作一致

### Requirement: 特化時機與順序

`monomorphizeGenericStructs` SHALL 在 `monomorphizeGenerics` 之後、`monomorphizeUnions` 之前執行，確保生成的 struct 定義在 codegen 預掃描階段可被收集。

#### Scenario: 執行順序
- **WHEN** 轉譯流程執行
- **THEN** 順序為：合併模組 → `monomorphizeGenerics` → `monomorphizeGenericStructs` → `monomorphizeUnions` → codegen

## MODIFIED Requirements

### Requirement: 轉譯器單態化流程

更新 `src/build/transpiler.go` 的 `Build` / `Transpile` 函式，在既有單態化 pass 之間插入 `monomorphizeGenericStructs(program)` 呼叫。

### Requirement: parseAnnotation 支援 generic 鍵

更新 `src/parser/parser.go` 的註解解析，將 `#{generic=[K,V]}` 中的陣列值解析為型別參數名列表，並附加至緊隨其後的 `StructDefinition` 或方法 `LetStatement`。

## REMOVED Requirements

### Requirement: 三份具體 hashmap 實作
**Reason**：由泛型模板自動特化取代，消除重複程式碼
**Migration**：`hashmap-str-i64`、`hashmap-i64-i64`、`hashmap-str-str` 由轉譯器自動生成；使用 `m [str]i64` 等 MapType 語法即可，無需手動引用具體 struct 名
