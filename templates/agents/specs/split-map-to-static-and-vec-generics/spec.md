# 拆分 static-hashmap 並以 vec 重寫 map 泛型 Spec

## Why

`src/std/collection/map.no` 目前以三份泛型模板（`hashmap-str-tmpl`、`hashmap-int-tmpl`、`hashmap-bool-tmpl`）提供固定容量 256（bool 為 2）的雜湊映射表。所有鍵/值槽位均為內聯固定陣列 `[256]str` / `[256]v` / `[256]i64`：

1. **容量固定無法成長**：超過建議裝載因子（≤ 0.75，即 ≤ 192 條）後，效能急劇下降；使用者無法存放超過 256 條目
2. **記憶體浪費**：即便只存 3 條資料，仍佔用完整 256 槽位（`[256]str` 約 256×128 bytes = 32KB）
3. **舊實作需保留**：固定容量版本在記憶體受限場景（嵌入式、即時系統）仍有價值，不應丟棄

本 Spec 將舊實作搬移至 `static-hashmap.no` 並改名為 `static-hashmap-{cat}-tmpl`，同時以 vec-based 動態成長實作取代 `map.no`，保留泛型模板架構。

## What Changes

- **搬移舊實作**：將 `src/std/collection/map.no` 的目前內容（三個 `-tmpl` 模板與 FNV 常量）搬移至 `src/std/collection/static-hashmap.no`
  - 模板重命名：`hashmap-{cat}-tmpl` → `static-hashmap-{cat}-tmpl`
  - 模板內部方法歸屬同步重命名（如 `hashmap-str-tmpl.put` → `static-hashmap-str-tmpl.put`）
  - **BREAKING**：`static-hashmap.no` 的模板不會被轉譯器自動特化（轉譯器僅尋找 `hashmap-{cat}-tmpl`）；本 Spec 不擴展擴展轉譯器，靜態版本暫為「保留原始碼」，供後續 Spec 以顯式用法（如 `static-hashmap-str-i64{}` literal）啟用
- **重寫 `map.no` 為 vec 泛型實作**：三個模板維持原名 `hashmap-{cat}-tmpl`，但欄位改用 `vec`：
  - `cap i64` — 當前容量（2 的冪次，初始 16）
  - `size i64` — 已佔用槽位數
  - `keys []str` / `[]k` — 鍵 vec（len = cap）
  - `vals []v` — 值 vec（len = cap）
  - `occ []i64` — 槽位狀態 vec（len = cap，0=空 / 1=佔用 / 2=墓碑）
- **動態成長（rehash）**：當 `size >= cap * 3 / 4` 時，容量加倍並重新雜湊所有 `occ == 1` 條目
- **保留泛型特化機制**：轉譯器 `monomorphizeGenericStructs` 無需修改，仍以 `hashmap-{cat}-tmpl` 為模板名、生成 `hashmap-{K}-{V}` 具體結構；新模板的欄位型別由 `collectStructTypeFields` 自動收集
- **保留墓碑機制**：`remove` 設 `occ[idx] = 2`，`get`/`put` 探測循環以 `occ != 0` 為繼續條件，`put` 優先復用墓碑槽位（與 `map-tombstone-container-values` Spec 一致）
- **保留容器型別值支援**：`init`/`clear` 不對 `vals` 執行 `= 0`，依賴 vec 的 `with-len` 預分配與編譯器 zeroinitializer

### BREAKING

- `static-hashmap.no` 的模板（`static-hashmap-{cat}-tmpl`）不會自動生成具體結構；若使用者直接寫 `static-hashmap-str-i64{}` literal，需等後續 Spec 擴展轉譯器方能生效
- `map.no` 的模板欄位結構變更（`[256]str` → `[]str` 等），但生成後的具體 struct 名稱 `hashmap-{K}-{V}` 不變，使用者程式碼（`m [str]i64`）無需修改

## Impact

- **Affected specs**：
  - `add-map-generics`（建立泛型模板機制，本 Spec 在其之上變更欄位型別）
  - `map-tombstone-container-values`（墓碑與容器值支援，本 Spec 保留語意並遷移至 vec 欄位）
- **Affected code**：
  - `src/std/collection/map.no`（完全重寫為 vec-based 泛型模板）
  - `src/std/collection/static-hashmap.no`（新檔案，承載舊固定容量實作，模板改名）
  - `src/build/llvm/stmt.go`（`emitInlineArrayFieldFree` 對 hashmap 內聯陣列欄位的釋放邏輯，在新實作中不再適用 — 新欄位為 vec，改由 `emitStructFieldsFree` → `emitStructFieldDataFree` / `emitDeepContainerFree` 處理；需確認既有 vec 欄位釋放路徑涵蓋 map 的所有鍵/值型別組合）
- **不受影響**：
  - `src/build/generic_structs.go`（`monomorphizeGenericStructs` 邏輯不變，仍以 `hashmap-{cat}-tmpl` 為模板名查找與特化）
  - `src/build/llvm/types.go`（`mapToLLVMType` 仍將 `[K]V` 映射至 `%hashmap-K-V`）
  - `src/build/llvm/expr.go`（`MapLiteral` codegen 仍生成 `init` + `put` 呼叫）
  - 使用者程式碼（`m [str]i64 = { 'a': 1 }`）語法與行為維持一致

## ADDED Requirements

### Requirement: 舊實作搬移至 static-hashmap.no

系統 SHALL 將 `src/std/collection/map.no` 的目前內容（三個 `-tmpl` 模板、FNV 常量、容量常數）搬移至 `src/std/collection/static-hashmap.no`，並將模板與方法重新命名加上 `static-` 前綴。

#### Scenario: 檔案建立
- **WHEN** 查看 `src/std/collection/static-hashmap.no`
- **THEN** 存在三個模板：`static-hashmap-str-tmpl`、`static-hashmap-int-tmpl`、`static-hashmap-bool-tmpl`
- **AND** 每個模板的所有方法歸屬同步改名（如 `static-hashmap-str-tmpl.put`、`static-hashmap-str-tmpl.get` 等）
- **AND** FNV-1a 常量（`FNV-OFFSET`、`FNV-PRIME`）與容量常數（`HASHMAP-STR-I64-CAP` 等）保留

#### Scenario: 模板欄位保留固定容量
- **WHEN** 查看 `static-hashmap-str-tmpl` struct 定義
- **THEN** 欄位仍為 `cap i64`、`keys [256]str`、`vals [256]v`、`occ [256]i64`、`size i64`（與舊 map.no 一致）

#### Scenario: 舊 map.no 內容清除
- **WHEN** 查看 `src/std/collection/map.no`
- **THEN** 不含舊的固定容量模板（`hashmap-str-tmpl` 等）— 這些已遷移至 static-hashmap.no

### Requirement: 新 map.no 採用 vec 欄位

`src/std/collection/map.no` SHALL 以 vec 欄位（`[]str`、`[]v`、`[]i64`）取代固定陣列（`[256]str`、`[256]v`、`[256]i64`），實現動態容量的泛型雜湊映射表。

#### Scenario: str 鍵模板欄位
- **WHEN** 查看 `hashmap-str-tmpl` struct 定義
- **THEN** 欄位為 `cap i64`、`size i64`、`keys []str`、`vals []v`、`occ []i64`
- **AND** 不含任何 `[N]t` 固定陣列欄位

#### Scenario: int 鍵模板欄位
- **WHEN** 查看 `hashmap-int-tmpl` struct 定義
- **THEN** 欄位為 `cap i64`、`size i64`、`keys []k`、`vals []v`、`occ []i64`

#### Scenario: bool 鍵模板欄位
- **WHEN** 查看 `hashmap-bool-tmpl` struct 定義
- **THEN** 欄位為 `cap i64`、`size i64`、`keys []bool`、`vals []v`、`occ []i64`
- **AND** 初始 `cap = 2`（true/false 直接索引，無需線性探測與擴容）

### Requirement: 初始容量與動態成長

新 map 模板 SHALL 以初始容量 16（bool 模板為 2）啟動，並在裝載因子超過 0.75 時自動擴容重新雜湊。

#### Scenario: 初始容量
- **WHEN** 呼叫 `m.init()` 後
- **THEN** `m.cap == 16`（bool 模板為 2）
- **AND** `m.size == 0`
- **AND** `m.keys`、`m.vals`、`m.occ` 的 len 與 cap 均為 16（bool 為 2）
- **AND** `m.occ` 所有元素為 0（空槽）

#### Scenario: 觸發擴容
- **WHEN** `m.size` 達到 `m.cap * 3 / 4`（如 cap=16 時 size 達 12），下次 `put` 觸發擴容
- **THEN** 容量加倍（cap=32），分配新的 keys/vals/occ vec（len=32）
- **AND** 所有 `occ == 1` 條目以新 cap 重新雜湊後插入新 vec
- **AND** `m.size` 不變，`m.cap` 更新為 32

#### Scenario: 多次擴容
- **WHEN** 連續插入 100 條資料
- **THEN** cap 經歷 16 → 32 → 64 → 128 → 256 的成長序列
- **AND** 所有插入的資料均可透過 `get` 找回

#### Scenario: bool 模板不擴容
- **WHEN** bool 模板呼叫 `put` 且已滿（兩個槽位均佔用）
- **THEN** 不擴容（bool 鍵僅 2 種可能，cap 固定為 2）
- **AND** 若 put 的 key 已存在，更新值；否則回傳 `is-new = false`（不插入）

### Requirement: rehash 方法

新 map 模板 SHALL 提供私有 `rehash` 方法，配置新容量的 keys/vals/occ vec，將舊資料重新雜湊後遷移。

#### Scenario: rehash 流程
- **WHEN** 呼叫 `m.rehash(new-cap)`（new-cap 為 2 的冪次）
- **THEN** 配置 `new-keys = []k.with-len(new-cap)`、`new-vals = []v.with-len(new-cap)`、`new-occ = []i64.with-len(new-cap)`
- **AND** `new-occ` 所有元素為 0（依賴 `with-len` 的 zeroinitializer）
- **AND** 遍歷舊 `occ == 1` 槽位，以新 cap 重新計算 hash，線性探測插入新 vec
- **AND** 舊 vec 的資料由編譯器在 `rehash` 結束時自動釋放（vec 重新賦值觸發舊 buffer free）

#### Scenario: rehash 後探測鏈重建
- **WHEN** rehash 完成
- **THEN** 新 vec 中所有 `occ == 1` 條目的探測鏈連續無斷裂（無墓碑，因 rehash 過程不遷移墓碑）

### Requirement: 保留墓碑機制

新 map 模板 SHALL 保留 `map-tombstone-container-values` Spec 的墓碑語意：`remove` 設 `occ[idx] = 2`，`get`/`put` 探測以 `occ != 0` 為繼續條件，`put` 復用首個墓碑槽位。

#### Scenario: remove 標記墓碑
- **WHEN** 呼叫 `m.remove('foo')` 且 'foo' 存在於槽位 idx
- **THEN** `occ[idx] = 2`，`keys[idx]`/`vals[idx]` 保持原值，`size` 減 1

#### Scenario: get 跳過墓碑
- **WHEN** 探測鏈上有墓碑（occ==2），目標 key 在墓碑之後
- **THEN** 跳過墓碑繼續探測，找到目標 key

#### Scenario: put 復用墓碑
- **WHEN** 探測鏈上有墓碑 idx_t，未找到相同 key
- **THEN** 在 idx_t 插入新鍵值對，`occ[idx_t] = 1`，`size` 加 1

### Requirement: 保留容器型別值支援

新 map 模板 SHALL 支援容器型別值（vec/str/struct 等），`init`/`clear` 不對 `vals` 執行 `= 0`，依賴 vec `with-len` 預分配與編譯器 zeroinitializer。

#### Scenario: vec 值特化
- **WHEN** v 特化為 `[]i64`，呼叫 `m.put('k', [1, 2, 3])`
- **THEN** `.vals[idx] = val` 由編譯器執行深拷貝（複製 vec 的 data buffer）
- **AND** map 作用域結束時，`emitStructFieldsFree` 遞迴釋放 `vals` vec 的每個元素與 data buffer

#### Scenario: str 值特化
- **WHEN** v 特化為 `str`，呼叫 `m.put('k', 'long-string-...')`
- **THEN** `.vals[idx] = val` 深拷貝 `%str-long`（malloc 新 buffer 複製 data）
- **AND** 無 double-free

#### Scenario: 標量值特化
- **WHEN** v 特化為 `i64`，呼叫 `m.put('k', 42)`
- **THEN** `.vals[idx] = val` 直接 store，無深拷貝

### Requirement: 方法齊全

每個新 map 模板 SHALL 提供完整方法集：`init`、`hash`、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`、`rehash`。

#### Scenario: str 模板方法
- **WHEN** 查看 `hashmap-str-tmpl` 的方法定義
- **THEN** 存在 `init`、`hash`、`str-eq`、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`、`rehash`

#### Scenario: int 模板方法
- **WHEN** 查看 `hashmap-int-tmpl` 的方法定義
- **THEN** 存在 `init`、`hash`、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`、`rehash`（int 模板無需 `str-eq`）

#### Scenario: bool 模板方法
- **WHEN** 查看 `hashmap-bool-tmpl` 的方法定義
- **THEN** 存在 `init`、`hash`、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`（bool 無 `rehash`，cap 固定為 2）

### Requirement: for-each 遍歷

`for-each` 方法 SHALL 遍歷所有 `occ == 1` 的槽位，將鍵值寫入呼叫者提供的參數。

#### Scenario: 遍歷順序
- **WHEN** map 含 3 條資料（槽位 5、10、20 為 occ==1）
- **THEN** `for-each` 依槽位順序（5 → 10 → 20）將鍵值寫入參數
- **AND** 跳過 occ==0 與 occ==2 的槽位

### Requirement: 轉譯器與 codegen 相容性

新 map 模板的欄位型別變更（固定陣列 → vec）SHALL 不影響轉譯器 `monomorphizeGenericStructs` 與 codegen `mapToLLVMType` 的既有行為。

#### Scenario: 模板查找
- **WHEN** 轉譯器掃描 `program.Statements` 尋找 `hashmap-{cat}-tmpl` 模板
- **THEN** 仍能在新 `map.no` 中找到三個模板（名稱不變）

#### Scenario: 具體結構生成
- **WHEN** 程式使用 `m [str]i64`
- **THEN** 生成 `hashmap-str-i64` 結構，欄位為 `cap i64`、`size i64`、`keys []str`、`vals []i64`、`occ []i64`
- **AND** 結構名稱仍為 `hashmap-str-i64`，與 codegen 預期一致

#### Scenario: vec 欄位記憶體釋放
- **WHEN** map 變數離開作用域
- **THEN** `emitStructFieldsFree` 遞迴釋放 `keys`、`vals`、`occ` 三個 vec 欄位的 data buffer
- **AND** 對 heap-owning 元素型別（str-long / vec / struct），呼叫 `emitDeepContainerFree` 遞迴釋放元素
- **AND** 無 double-free、無記憶體洩漏

## MODIFIED Requirements

### Requirement: map.no 模板欄位結構

`src/std/collection/map.no` 的三個模板（`hashmap-str-tmpl`、`hashmap-int-tmpl`、`hashmap-bool-tmpl`）欄位從固定陣列改為 vec，並新增 `rehash` 方法支援動態成長（bool 模板除外）。

### Requirement: static-hashmap.no 模板命名

`src/std/collection/static-hashmap.no` 的三個模板命名從 `hashmap-{cat}-tmpl` 改為 `static-hashmap-{cat}-tmpl`，方法歸屬同步改名，避免與新 `map.no` 的模板衝突。

## REMOVED Requirements

### Requirement: map.no 固定容量 256 槽

**Reason**：由 vec 動態容量取代，支援任意數量條目
**Migration**：使用 `m [K]V` 語法自動獲得動態容量；若需固定容量 256 的舊行為，引用 `static-hashmap.no`（需後續 Spec 擴展轉譯器以支援顯式特化）
