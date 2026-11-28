# Tasks

實作分為四個階段：編譯器機制 → 原始碼清理 → 文件更新 → 驗證。

## 階段一：編譯器延遲零值機制

- [x] Task 1: 在 `src/build/llvm/generator.go` 新增返回值賦值追蹤狀態
  - 新增欄位 `retInitBitmapVar string`（LLVM 區域變數名，如 `%__ret_init_bitmap`）
  - 新增欄位 `retInitBits map[string]int`（out 參數名 → bit index，與 `outputParamOrder` 對齊）
  - 新增欄位 `hasRetInitCheck bool`（當且僅當存在 out 參數時為 true）
  - 在 `outputParamOrder` 建立後（既有的 `reset output param tracking` 區塊）同步初始化 `retInitBits`
  - 驗證：`go build ./...` 通過

- [x] Task 2: 函式 prologue 配置 `%__ret_init_bitmap` 並初始化為 0
  - 在 `src/build/llvm/stmt.go` 函式 prologue 區塊（既有 `outputParamOrder` 處理後）
  - 條件：`hasRetInitCheck == true`
  - 生成 `alloca i64` + `store i64 0`
  - **同時移除**：對 out 參數的 `store zeroinitializer` 指令（若當前 prologue 有生成）
  - 驗證：`go test ./build/llvm/` 通過（既有測試不回歸）

- [x] Task 3: 顯式賦值時設定對應 bit
  - 在 `src/build/llvm/stmt.go` 的賦值路徑（`LetStatement`、`MultiAssignStatement`、`IndexExpression` 寫入、`DotExpression` 寫入）
  - 當賦值目標為 out 參數時，生成 `or` + `store` 設定 `%__ret_init_bitmap` 對應 bit
  - 參考既有 `emitSetMovedBit` 的實作模式
  - 新增 helper `emitSetRetInitBit(sb, outName)`
  - 驗證：`go test ./build/llvm/` 通過

- [x] Task 4: `ReturnStatement` 補零邏輯
  - 在 `src/build/llvm/stmt.go` 的 `ReturnStatement` case（line ~3462）
  - 在 `flushOutputBindings` 之前新增 `emitRetInitZeroFill(sb)` 函式
  - 對每個 `retInitBits` 中的 out 參數：
    - 生成 `load i64` 載入 bitmap
    - 生成 `and` 檢查對應 bit
    - 生成 `icmp eq ... 0`
    - 生成 `br i1` 進入補零區塊或跳過
    - 補零區塊：`store zeroinitializer` 到 out 參數指標（依型別選擇：整數 `store i64 0`、str-long `store %str-long zeroinitializer`、struct `store %struct zeroinitializer`、option 用 nil codegen）
  - 補零完成後跳回正常 return 流程
  - 驗證：`go test ./build/llvm/` 通過

- [x] Task 5: option 型別補零為 nil
  - 在 Task 4 的補零路徑中，當 out 參數型別為 `?T` 時，呼叫既有的 nil codegen 路徑（而非 zeroinitializer）
  - 參考既有 `result = nil` 的 IR 生成
  - 驗證：手動檢查生成的 IR 確認 option 補零正確

## 階段二：原始碼清理（移除提前賦零值）

- [x] Task 6: `src/std/collection/map.no` 移除提前賦零值
  - `hashmap-str-tmpl.contains`：移除 `found = false`
  - `hashmap-str-tmpl.get`：移除 `result = nil`（含 `.size == 0` 早退路徑與探測結束未命中路徑）
  - `hashmap-str-tmpl.remove`：移除 `removed = false`
  - `hashmap-int-tmpl.*`、`hashmap-bool-tmpl.*`：同步移除
  - 必要時將 `result = nil; return` 改為裸 `return`
  - 驗證：`./bin/no vet src/std/collection/map.no` 通過

- [x] Task 7: `src/std/collection/static-hashmap.no` 移除提前賦零值
  - 三個 `static-hashmap-*-tmpl` 模板的所有方法同步處理
  - 驗證：`./bin/no vet src/std/collection/static-hashmap.no` 通過

- [x] Task 8: 其他 `src/std` 檔案清理
  - `src/std/collection/str-map.no`（line 94, 109, 114, 125）
  - `src/std/collection/str-set.no`（line 80, 97）
  - `src/std/set.no`（line 57, 96）
  - `src/std/vec.no`（line 150）
  - `src/std/encoding/pem.no`（line 110）
  - grep 其他命中檔案並清理
  - 驗證：`./bin/no vet src/std/...` 通過

- [x] Task 9: `tests/` 與 `bench/` 同步清理
  - 掃描所有測試與 bench 檔案，移除相同的提前賦零值模式
  - 驗證：`./bin/no vet tests/...` 通過（不回歸）

## 階段三：文件與 skills 更新

- [x] Task 10: `docs/` 新增延遲零值說明
  - 在適當的 docs 檔案（如語言參考、風格指南）新增章節
  - 說明：函式 prologue 不對 out 參數賦零值；返回時未賦值自動補零；option 預設 nil
  - 給出推薦寫法與反模式對比

- [x] Task 11: `.trae/skills/nolang-syntax/SKILL.md` 補充
  - 在 Functions 或 Code Style 章節新增子節「返回值變數延遲零值」
  - 包含範例：`contains`、`get`、`remove` 的推薦寫法
  - 說明編譯器自動補零機制

- [x] Task 12: `.agents/skills/debug-nolang/SKILL.md` 補充
  - 在除錯提示章節新增：返回值出現非預期零值時，檢查是否遺漏顯式賦值
  - 說明 `%__ret_init_bitmap` 的角色

## 階段四：驗證

- [x] Task 13: 回歸驗證
  - `make no` 通過
  - `make lsp` 通過
  - `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過（除 pre-existing `TestLoadPackageTestDir`）
  - `./bin/no vet src/std/collection/map.no` 通過
  - `./bin/no vet src/std/collection/static-hashmap.no` 通過
  - `./bin/no vet tests/map-generics.no` 通過
  - `./bin/no vet tests/number-generic.no` 通過（無回歸）
  - 若 `%data-len` pre-existing bug 已修復，`./bin/no build tests/map-generics.no` 通過且輸出符合預期

- [x] Task 14: 運行時行為驗證（IR 對比因無 `--emit-ir` 選項改以運行時驗證）
  - 撰寫 `contains-test = (key str) (found bool) { key == 'a' -> found = true }`
  - 編譯並執行：`contains-test('a')` 返回 1（顯式賦值路徑）
  - `contains-test('b')` 返回 0（未賦值路徑，編譯器自動補零）
  - 驗證機制正確區分顯式賦值與未賦值路徑

# Task Dependencies

- Task 1, 2 必須先完成（基礎資料結構與 prologue）
- Task 3 依賴 Task 1, 2（bit 設定依賴 bitmap 變數）
- Task 4 依賴 Task 3（補零邏輯依賴 bit 狀態）
- Task 5 依賴 Task 4（option 補零為 Task 4 的特化）
- Task 6, 7, 8 可平行（獨立檔案清理，依賴 Task 5 完成的編譯器支援）
- Task 9 依賴 Task 6-8（測試清理與原始碼清理一致）
- Task 10, 11, 12 可平行（文件獨立）
- Task 13 依賴所有前序任務
- Task 14 依賴 Task 13
