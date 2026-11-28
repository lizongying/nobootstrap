# Map 關鍵字與 HashMap 實作 Spec

## Why

Nolang 已具備 `arr`（固定大小陣列）與 `vec`（動態切片），但缺少關聯式容器（key-value 映射）。`src/std/map/` 目錄下雖已有 `str-map.no`、`linked-hash-map.no`、`tree-map.no` 等獨立實作，但它們是各自獨立的具名型別，缺乏統一的 `map[K]V` 語法與可切換的預設實作機制。

使用者需要：
1. 以 `m [K]V` 簡潔語法宣告映射容器（K 為具體型別，非數量）
2. 以 `{ k1:v1, k2:v2 }` 字面量初始化
3. `map` 作為保留關鍵字，允許切換不同底層實作（預設 hashmap）

## What Changes

- **新增 lexer 關鍵字**：`map` 加入保留字表（TokenType `MAP`）
- **新增 AST 節點**：`MapType{ Key Type; Value Type }` 與 `MapLiteral{ Pairs []MapPair }`
- **解析器語法**：
  - 變數宣告：`m [str]i64`（中括號內為「鍵型別」，與 arr 的「數量」區分）
  - 字面量：`m [str]i64 = { 'a':0, 'b':1 }`（支援逗號或換行分隔）
  - 索引讀取：`m[key]`、索引賦值：`m[key] = val`
- **語意消歧義規則**（`[X]Y` 解析）：
  1. `X` 為整數字面量 → `ArrayType`（既有行為）
  2. `X` 為 `?` 或空 → `SliceType`（既有行為）
  3. `X` 為識別字且為已知型別名稱（內建型別 str/i64/u64/bool...，或已註冊的 struct/enum/union alias）→ `MapType`
  4. `X` 為識別字但非已知型別 → `ArrayType`（保留 `[n]t` 數量泛型行為）
- **`map` 關鍵字用途**：
  - 顯式形式：`m map[str]i64`（與 `m [str]i64` 等價，用於歧義情境）
  - 切換實作：`map.impl = 'tree-map'`（原始檔頂層宣告）或 `package.jsonc` 的 `compiler.map-impl` 欄位
- **`src/std/map/map.no` 預設實作**：
  - 定義 `hashmap` struct（泛型 `[K]V`），底層使用 FNV-1a 雜湊
  - 支援方法：`init`、`put`、`get`、`contains`、`remove`、`len`、`for-each`、`clone`、`clear`
  - 對 `int` 系鍵使用模數雜湊；對 `str` 鍵使用 FNV-1a；對 `bool` 鍵直接索引
- **LLVM codegen**：`map[K]V` 在 LLVM 層降階為 `%hashmap-K-V` 結構（含 `cap`、`size`、`buckets` 指標等欄位）
- **`map.no` 檔案**：作為預設入口，匯出 `hashmap` 並透過 `map.impl` 切換可重新綁定至 `tree-map`、`linked-hash-map` 等
- **文件更新**：`src/std/types.no` 第 96-101 行更新為新語法說明

### BREAKING
- `map` 成為保留關鍵字，使用者無法再以 `map` 作為變數/函數名稱（需改名）
- 既有使用 `[識別字]型別` 且該識別字恰為型別名稱（如 `str`）的 arr 程式碼將被重新分類為 map；此為罕見情境，遷移方式為加上顯式大小或改用 `arr` 別名

## Impact

- **Affected specs**：
  - `std-net`（http.no 使用 header map 可能受影響 — 需審查）
  - `deque-struct-methods`（容器方法命名一致性）
- **Affected code**：
  - `src/lexer/token.go`（新增 MAP keyword）
  - `src/parser/ast.go`（新增 MapType、MapLiteral、MapPair 節點）
  - `src/parser/parser.go`（parseTypeExpression、parseArrayLiteral、parseIndexExpression 改寫）
  - `src/parser/constants.go`（已存在 ValueTypeMap，無需新增）
  - `src/build/llvm/expr.go`（MapLiteral codegen）
  - `src/build/llvm/stmt.go`（MapType 變數宣告 codegen）
  - `src/build/llvm/type.go`（mapToLLVMType 新增 MapType case）
  - `src/build/llvm/generator.go`（struct 註冊）
  - `src/std/map/map.no`（核心實作，目前為空）
  - `src/std/types.no`（文件更新）
  - `src/build/pkg.go`（CompilerOptions 新增 `MapImpl string` 欄位）

## ADDED Requirements

### Requirement: Map Type Declaration
系統 SHALL 支援以 `m [K]V` 語法宣告映射變數，其中 K 為鍵型別、V 為值型別，並與既有 `[N]T` 陣列型別透過語意規則消歧義。

#### Scenario: 內建型別作為鍵
- **WHEN** 使用者寫 `m [str]i64`
- **THEN** 解析為 `MapType{Key: str, Value: i64}`，變數 `m` 型別為 hashmap-str-i64

#### Scenario: 顯式 map 關鍵字形式
- **WHEN** 使用者寫 `m map[str]i64`
- **THEN** 解析結果與 `m [str]i64` 相同

#### Scenario: 與陣列消歧義
- **WHEN** 使用者寫 `[10]i64`（整數字面量）
- **THEN** 解析為 `ArrayType{Size: 10, Elem: i64}`
- **WHEN** 使用者寫 `[n]i64` 且 `n` 非已知型別名稱
- **THEN** 解析為 `ArrayType{Size: n, Elem: i64}`（保留數量泛型行為）

### Requirement: Map Literal Initialization
系統 SHALL 支援以 `{ k1:v1, k2:v2 }` 字面量初始化 map，並允許逗號或換行作為分隔。

#### Scenario: 逗號分隔
- **WHEN** 使用者寫 `m [str]i64 = { 'a':0, 'b':1 }`
- **THEN** 生成依序 `put('a', 0)` 與 `put('b', 1)` 的初始化代碼

#### Scenario: 換行分隔
- **WHEN** 使用者寫多行字面量（每行一對，無逗號）
- **THEN** 解析成功，等價於逗號分隔形式

#### Scenario: 空字面量
- **WHEN** 使用者寫 `m [str]i64 = {}`
- **THEN** 建立空 map，`size == 0`

### Requirement: Map Indexing
系統 SHALL 支援以 `m[key]` 讀取值、以 `m[key] = val` 寫入值。

#### Scenario: 讀取
- **WHEN** 使用者寫 `v = m['a']`
- **THEN** 編譯為呼叫 `m.get('a', found, v)`；若 key 不存在，`found` 為 0 且 `v` 為零值

#### Scenario: 寫入
- **WHEN** 使用者寫 `m['a'] = 42`
- **THEN** 編譯為呼叫 `m.put('a', 42, _)`

### Requirement: Default Hashmap Implementation
`src/std/map/map.no` SHALL 提供 `hashmap` 預設實作，支援任意可雜湊鍵型別。

#### Scenario: 字串鍵
- **WHEN** map 鍵型別為 `str`
- **THEN** 使用 FNV-1a 雜湊

#### Scenario: 整數鍵
- **WHEN** map 鍵型別為 `i64`/`u64`/`i32` 等
- **THEN** 使用 `key & (cap - 1)` 模數雜湊

#### Scenario: 布林鍵
- **WHEN** map 鍵型別為 `bool`
- **THEN** 直接以 0/1 索引雙槽桶

### Requirement: Implementation Switching
系統 SHALL 允許切換 map 的底層實作。

#### Scenario: 原始檔切換
- **WHEN** 使用者在 .no 檔案頂層寫 `map.impl = 'tree-map'`
- **THEN** 後續 `m [str]i64` 宣告使用 tree-map 結構而非 hashmap

#### Scenario: package.jsonc 切換
- **WHEN** `package.jsonc` 的 `compiler.map-impl` 設為 `"linked-hash-map"`
- **THEN** 該套件內所有 map 宣告使用 linked-hash-map 結構

### Requirement: Map Methods
hashmap 實作 SHALL 提供以下方法（與既有容器方法命名一致）：

- `init()` — 初始化
- `put(key, val, is-new)` — 插入或更新
- `get(key, found, result)` — 查詢
- `contains(key, found)` — 檢查鍵存在
- `remove(key, removed)` — 刪除
- `len() (n i64)` — 元素數量
- `clear()` — 清空
- `clone() (dst)` — 複製
- `for-each(k, v)` — 迭代

## MODIFIED Requirements

### Requirement: parseTypeExpression
更新 `parseTypeExpression`（parser.go line 6081）的 `LBRACKET` case，加入語意消歧義規則：當中括號內為識別字時，查詢型別符號表判斷為 MapType 或 ArrayType。

### Requirement: parseIndexExpression
更新 `parseIndexExpression`（parser.go line 5567）的索引讀取路徑，當左值為 MapType 時生成 map-get 呼叫；當左值為 MapType 且位於賦值左側時生成 map-put 呼叫。

## REMOVED Requirements

### Requirement: map as Plain Identifier
**Reason**：`map` 升級為保留關鍵字
**Migration**：既有以 `map` 為變數/函數名稱的程式碼需改名（如 `m`、`tbl`、`dict`）
