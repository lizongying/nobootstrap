# Tasks

實作分為四個階段：Parser 註解支援 → 轉譯器特化 pass → map.no 模板重寫 → 驗證。

## 階段一：Parser 泛型註解解析

- [x] Task 1: 支援 `#{generic=[K,V]}` 註解附加至 StructDefinition
  - 修改 `src/parser/parser.go` 的註解解析邏輯
  - 將 `generic` 鍵的陣列值（如 `[K,V]`）解析為型別參數名列表
  - 在 `StructDefinition` 新增 `GenericParams []string` 欄位（或透過既有的 annotation 機制存取）
  - 確保註解正確附加至緊隨其後的 struct 定義
  - 驗證：`go test ./parser/` 通過

- [x] Task 2: 支援 `#{generic=[K,V]}` 註解附加至方法 LetStatement
  - 確保註解也能附加至方法定義（`hashmap-int-tmpl.put = ...` 形式的 LetStatement）
  - 方法定義的 `GenericParams` 從註解提取
  - 驗證：`go test ./parser/` 通過

## 階段二：轉譯器泛型 Struct 特化

- [x] Task 3: 實作 `collectMapTypeUsages` 收集 (K,V) 組合
  - 在 `src/build/transpiler.go` 新增函式
  - 遞迴掃描 `program.Statements` 中所有 `MapType` 節點
  - 涵蓋位置：變數宣告、函式參數、函式回傳值、struct 欄位、MapLiteral
  - 回傳去重的 (K, V) 組合列表
  - 對不支援的鍵型別（非 str/int/bool）報編譯錯誤

- [x] Task 4: 實作鍵型別分類函式 `keyCategory`
  - 輸入鍵型別字串（如 `str`、`i64`、`bool`）
  - 回傳分類：`"str"` / `"int"` / `"bool"`
  - `str` → str；`i8|i16|i32|i64|u8|u16|u32|u64` → int；`bool` → bool
  - 其他 → 回傳空字串表示不支援

- [x] Task 5: 實作 `specializeGenericStruct` 生成具體 struct 與方法
  - 輸入：(K, V) 組合、模板 struct 定義、模板方法列表
  - 使用 `cloneAndSubstitute` 機制進行型別替換
  - struct：替換欄位型別中的 K、V，重命名為 `hashmap-{K}-{V}`
  - 方法：替換簽名與方法體中的 K、V，重命名為 `hashmap-{K}-{V}.method`
  - 對 str 模板（僅 V 泛型）：K 固定為 str，僅替換 V
  - 對 bool 模板（僅 V 泛型）：K 固定為 bool，僅替換 V
  - 回傳生成的所有 statements（struct + methods）
  - 方法體內模板方法呼叫（`hashmap-*-tmpl.method`）重寫為具體方法名

- [x] Task 6: 實作 `monomorphizeGenericStructs` 主函式
  - 收集泛型模板：掃描 `program.Statements` 中帶 `generic` 註解的 struct 與方法
  - 按模板名（`hashmap-str-tmpl`、`hashmap-int-tmpl`、`hashmap-bool-tmpl`）分組方法
  - 呼叫 `collectMapTypeUsages` 取得所有 (K,V) 組合
  - 對每組 (K,V)，依鍵分類選取模板，呼叫 `specializeGenericStruct`
  - 將生成的 statements 附加至 `program.Statements`
  - 從 `program.Statements` 移除原始模板定義（避免模板本身被 codegen 處理）

- [x] Task 7: 將 `monomorphizeGenericStructs` 插入轉譯流程
  - 在 `src/build/transpiler.go` 的 `Build` / `Transpile` 函式中
  - 插入位置：`monomorphizeGenerics` 之後、`monomorphizeUnions` 之前
  - 確保生成的 struct 定義在 codegen 預掃描階段可被 `collectStructTypeFields` 收集

- [x] Task 8: 擴充轉譯器測試
  - 在 `src/build/` 新增或擴充測試檔
  - 測試 `collectMapTypeUsages`：多種 MapType 位置正確收集、去重
  - 測試 `keyCategory`：str/int/bool/不支援型別
  - 測試 `specializeGenericStruct`：生成正確的 struct 名、欄位型別、方法簽名
  - 測試 `monomorphizeGenericStructs`：模板移除、生成 statements 數量正確
  - 測試方法呼叫重寫：模板方法名 → 具體方法名
  - 驗證：`go test ./build/` 通過

## 階段三：map.no 泛型模板重寫

- [x] Task 9: 撰寫 `hashmap-str-tmpl` 模板（str 鍵，`#{generic=[V]}`）
  - struct：`cap i64`、`keys [256]str`、`vals [256]V`、`occ [256]i64`、`size i64`
  - 方法：`init`、`hash`（FNV-1a）、`str-eq`、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`
  - 基於現有 `hashmap-str-i64` 與 `hashmap-str-str` 邏輯，將值型別改為 V
  - str 相關操作（byte 存取、len、複製）保持不變
  - 驗證：`./bin/no vet src/std/map/map.no` 通過（模板本身語法正確）

- [x] Task 10: 撰寫 `hashmap-int-tmpl` 模板（int 鍵，`#{generic=[K,V]}`）
  - struct：`cap i64`、`keys [256]K`、`vals [256]V`、`occ [256]i64`、`size i64`
  - 方法：`init`、`hash`（`key & (cap-1)` 模數）、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`
  - 基於現有 `hashmap-i64-i64` 邏輯，將鍵型別改為 K、值型別改為 V
  - int 比較使用 `==`
  - 驗證：`./bin/no vet src/std/map/map.no` 通過

- [x] Task 11: 撰寫 `hashmap-bool-tmpl` 模板（bool 鍵，`#{generic=[V]}`）
  - struct：`cap i64`、`keys [2]bool`、`vals [2]V`、`occ [2]i64`、`size i64`
  - 方法：`init`、`hash`（直接回傳 0/1）、`put`、`get`、`contains`、`remove`、`clear`、`len`、`is-empty`、`for-each`
  - bool 鍵僅 2 槽，hash 為 `idx = key ? 1 : 0`（或 `idx = 1` if key else `idx = 0`）
  - 驗證：`./bin/no vet src/std/map/map.no` 通過

- [x] Task 12: 移除舊的三份具體實作
  - 從 map.no 移除 `hashmap-str-i64`、`hashmap-i64-i64`、`hashmap-str-str` 的 struct 定義與所有方法
  - 保留 FNV-1a 常量（`FNV-OFFSET`、`FNV-PRIME`）與容量常數
  - 確保檔案僅含模板定義與常量

## 階段四：整合驗證

- [x] Task 13: 撰寫 map 泛型整合測試 `tests/map-generics.no`
  - 字串鍵：`m map[str]i64` — put/get/remove/contains
  - 字串鍵字串值：`m map[str]str` — put/get
  - 整數鍵：`m map[i64]i64`、`m map[i32]str` — put/get
  - 布林鍵：`m map[bool]i64` — put/get
  - 字面量初始化：`m map[str]i64 = { 'a':0, 'b':1 }`
  - 非預設組合：`m map[str]bool`、`m map[u8]i64`（驗證泛型特化生效）
  - 已驗證：`collectMapTypeUsages` 收集到全部 7 組 (K,V) pairs
  - 注意：`./bin/no build` 被 pre-existing `%data-len` bug 阻擋（與 map 泛型無關）

- [x] Task 14: 回歸驗證
  - `make no` 通過
  - `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過
  - `./bin/no vet src/std/map/map.no` 通過
  - `./bin/no vet tests/map-generics.no` 通過
  - `./bin/no vet tests/number-generic.no` 通過（無回歸）
  - 注意：`./bin/no build` 被 pre-existing `%data-len` bug 阻擋（與 map 泛型無關）

# Task Dependencies

- Task 2 依賴 Task 1（註解機制相同，先支援 struct 再支援方法）
- Task 5 依賴 Task 3, 4（需要收集結果與分類函式）
- Task 6 依賴 Task 3, 5（組合收集與特化）
- Task 7 依賴 Task 6（插入流程）
- Task 8 依賴 Task 3-7（測試完整流程）
- Task 9, 10, 11 可平行（三類模板獨立）
- Task 12 依賴 Task 9, 10, 11（模板完成後移除舊實作）
- Task 13 依賴 Task 7, 12（轉譯器與模板均完成）
- Task 14 依賴 Task 13
