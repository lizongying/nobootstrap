# 延遲返回值零值初始化 Spec

## Why

`src/std`、`tests`、`bench` 中大量函式採用「提前賦零值」模式以確保所有返回路徑都有明確值，例如：

```no
hashmap-str-tmpl.contains = (key str) (found bool) {
    found = false              ; 提前賦零值
    val ?v = .get(key)
    val: {
        ok -> found = true
        err -> {}
        nil -> {}
    }
}
```

問題：

1. **效能損失**：每個返回值變數在函式 prologue 後立即產生一條 `store` 零值指令，即便後續所有路徑都會顯式賦值，該 store 仍然被執行；熱點函式累積影響可觀
2. **可讀性差**：開發者需手動維護「先賦零、再覆寫」的冗餘邏輯，容易遺漏或與實際預設值不一致
3. **option 型別冗餘**：`?T` 返回值語意上預設即為 `nil`，提前寫 `result = nil` 是無意義的重複
4. **與延遲 move 機制不一致**：編譯器已透過 `%__move_bitmap` 與 `outBindState` 實現 move 的延遲追蹤，返回值變數的零值初始化卻仍是「立即賦值」「立即 store」模型，前後不一致

本 Spec 統一返回值變數的初始化語意：宣告時不賦零值，函式返回時若仍未被賦值則由編譯器自動補零值/預設值（option 補 `nil`）。

## What Changes

- **編譯器/codegen 層**：`src/build/llvm/stmt.go` 的函式 prologue 不再對返回值變數（`outputParamNames` 中的名稱）立即 `store zeroinitializer`
  - 新增「返回值賦值狀態」追蹤：以 function-level u64 bitmap（`%__ret_init_bitmap`）記錄每個 out 參數是否被顯式賦值，語意與 `%__move_bitmap` 對稱
  - `ReturnStatement` 處理路徑在 `flushOutputBindings` 之前對所有未賦值的 out 參數補發零值 store
  - 顯式賦值（`name = expr`、`name[i] = expr`、`name.field = expr`）觸發對應 bit 的設定
  - option 型別的零值為 `nil`（即 `%str-long zeroinitializer` / 整數 0 + tag 0，沿用現有 nil codegen）
- **原始碼層（src/std）**：移除所有「提前賦零值」的冗餘賦值，包含但不限於：
  - `src/std/collection/map.no`（`found = false`、`result = nil`、`removed = false`、`empty = false`）
  - `src/std/collection/static-hashmap.no`
  - `src/std/collection/str-map.no`、`src/std/collection/str-set.no`
  - `src/std/set.no`、`src/std/vec.no`
  - `src/std/encoding/pem.no`
  - 其他 grep 命中的檔案
- **測試/bench 層**：`tests/` 與 `bench/` 目錄下的測試檔案同步移除提前賦零值
- **文件層**：
  - `docs/` 中說明返回值變數的延遲零值語意
  - `.trae/skills/nolang-syntax/SKILL.md` 與 `.agents/skills/debug-nolang/SKILL.md` 補充說明

### BREAKING

- 編譯器行為變更：返回值變數在 prologue 不再保證為零值；依賴「未賦值即未定義」的舊行為（理論上不應存在，因舊程式碼均顯式賦零值）的程式碼將獲得編譯器自動補零值，行為等價
- 生成的 LLVM IR 結構變更：函式 prologue 少一條 store 指令、return 前可能多一條補零 store（僅在未賦值路徑）；效能淨增益

## Impact

- **Affected specs**：
  - `split-map-to-static-and-vec-generics`（新 map.no 採用提前賦零值，需移除）
  - `map-tombstone-container-values`（墓碑相關方法同樣採用提前賦零值）
  - `add-map-generics`（map 模板原始實作）
- **Affected code**：
  - `src/build/llvm/stmt.go`（prologue 與 ReturnStatement 路徑）
  - `src/build/llvm/generator.go`（新增 `retInitBitmapVar`、`retInitBits` 等追蹤狀態）
  - `src/std/**/*.no`（移除提前賦零值）
  - `tests/**/*.no`（同步移除）
  - `bench/**/*.no`（同步移除）
  - `docs/**/*.md`、`.trae/skills/nolang-syntax/SKILL.md`、`.agents/skills/debug-nolang/SKILL.md`
- **不受影響**：
  - 函式呼叫端（caller）語意：caller 仍負責初始化 out 參數容器，本 Spec 不變
  - `?T` option 的 nil codegen 路徑（沿用既有）

## ADDED Requirements

### Requirement: 返回值變數延遲零值初始化

函式 prologue SHALL NOT 對返回值變數（out 參數）立即 `store zeroinitializer`；返回值變數的零值 SHALL 由編譯器在 `ReturnStatement` 處理時對未賦值的 out 參數補發。

#### Scenario: 顯式賦值路徑不補零
- **WHEN** 函式所有返回路徑均對 out 參數顯式賦值
- **THEN** 編譯器不生成任何零值 store 指令
- **AND** 返回時直接載入 out 參數值返回

#### Scenario: 未賦值路徑補零
- **WHEN** 函式某條返回路徑未對 out 參數 `found` 顯式賦值
- **THEN** `ReturnStatement` 處理時檢查 `%__ret_init_bitmap` 對應 bit
- **AND** 若 bit 為 0，補發 `store zeroinitializer` 到 `found` 指標
- **AND** 返回 `found` 的零值

#### Scenario: option 返回值預設 nil
- **WHEN** out 參數型別為 `?T`，返回路徑未賦值
- **THEN** 編譯器補發 `nil`（即 option 的零值 codegen）
- **AND** 不需要開發者提前寫 `result = nil`

#### Scenario: 顯式賦值標記 bit
- **WHEN** 函式體內執行 `found = true`、`result = .vals[idx]`、`found[i] = x`、`result.field = y` 等顯式賦值
- **THEN** 編譯器設定 `%__ret_init_bitmap` 對應 bit
- **AND** 後續若再次賦值不影響 bit（一旦賦值即視為已初始化）

#### Scenario: 分支內賦值的隔離
- **WHEN** 在 `if` 分支內對 out 參數賦值，分支外未賦值
- **THEN** 編譯器在分支 merge 後以 PHI 或 runtime bitmap 判定是否已賦值
- **AND** 若分支未命中（runtime path），返回時補零

### Requirement: 程式碼風格移除提前賦零值

`src/std`、`tests`、`bench` 中的函式 SHALL NOT 在 prologue 後立即對返回值變數賦零值；依賴編譯器的延遲零值機制。

#### Scenario: 移除 found = false 模式
- **WHEN** 查看任一 `hashmap-*-tmpl.contains` 方法
- **THEN** 函式體開頭不含 `found = false`
- **AND** 僅在 `ok ->` 分支內寫 `found = true`

#### Scenario: 移除 result = nil 模式
- **WHEN** 查看任一 `hashmap-*-tmpl.get` 方法
- **THEN** 函式體開頭不含 `result = nil`
- **AND** `.size == 0` 早退路徑可改為裸 `return`（編譯器自動補 nil）
- **AND** 探測結束未命中路徑可改為裸 `return`

#### Scenario: 移除 removed = false / empty = false 模式
- **WHEN** 查看 `remove`、`is-empty` 等方法
- **THEN** 不含提前的 `removed = false` / `empty = false` 賦值
- **AND** 依賴編譯器在未命中分支自動補零值

### Requirement: 文件說明

`docs/` 與相關 skills SHALL 說明返回值變數的延遲零值語意。

#### Scenario: nolang-syntax SKILL 補充
- **WHEN** 查看 `.trae/skills/nolang-syntax/SKILL.md`
- **THEN** 含「返回值變數延遲零值」章節
- **AND** 說明：函式 prologue 不對 out 參數賦零值；返回時未賦值則自動補零；option 預設 nil
- **AND** 給出推薦寫法範例（無提前賦零）

#### Scenario: debug-nolang SKILL 補充
- **WHEN** 查看 `.agents/skills/debug-nolang/SKILL.md`
- **THEN** 含除錯提示：若返回值出現非預期零值，檢查是否遺漏顯式賦值

## MODIFIED Requirements

### Requirement: 函式 prologue 初始化

函式 prologue 不再對 out 參數執行 `store zeroinitializer`；僅配置 `%__ret_init_bitmap` 並初始化為 0（當且僅當存在 out 參數時）。

### Requirement: ReturnStatement 處理

`ReturnStatement` 處理路徑在 `flushOutputBindings` 之前，先掃描 `%__ret_init_bitmap`，對所有 bit 為 0 的 out 參數補發零值 store，再執行既有的 flush 與 ret 流程。

## REMOVED Requirements

### Requirement: 返回值變數提前賦零值

**Reason**：由編譯器延遲零值機制取代，避免冗餘 store 並提升可讀性
**Migration**：所有 `src/std`、`tests`、`bench` 中的提前賦零值語句直接刪除；編譯器自動補零確保行為等價
