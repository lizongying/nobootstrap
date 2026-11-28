# Checklist

## 階段一：編譯器延遲零值機制

- [x] `src/build/llvm/generator.go` 新增 `retInitBitmapVar`、`retInitBits`、`hasRetInitCheck` 欄位
- [x] `retInitBits` 在 `outputParamOrder` 建立後同步初始化（out 參數名 → bit index）
- [x] `hasRetInitCheck` 僅在存在 out 參數時為 true
- [x] `go build ./...` 通過
- [x] 函式 prologue 配置 `%__ret_init_bitmap`（alloca i64 + store 0），僅當 `hasRetInitCheck == true`
- [x] prologue 移除對 out 參數的 `store zeroinitializer`
- [x] `go test ./build/llvm/` 通過（既有測試不回歸）
- [x] `LetStatement` / `MultiAssignStatement` / `IndexExpression` / `DotExpression` 寫入路徑對 out 參數賦值時呼叫 `emitSetRetInitBit`
- [x] `emitSetRetInitBit` 生成 `or` + `store` 設定對應 bit（參考 `emitSetMovedBit` 模式）
- [x] `go test ./build/llvm/` 通過
- [x] `ReturnStatement` 在 `flushOutputBindings` 之前呼叫 `emitRetInitZeroFill`
- [x] `emitRetInitZeroFill` 對每個 bit 為 0 的 out 參數補發零值 store
- [x] 補零路徑依型別選擇：整數 `store i64 0`、str-long `store %str-long zeroinitializer`、struct `store %struct zeroinitializer`
- [x] option 型別補零為 nil（呼叫既有 nil codegen，非 zeroinitializer）
- [x] 補零完成後跳回正常 return 流程
- [x] `go test ./build/llvm/` 通過

## 階段二：原始碼清理

### src/std/collection/map.no
- [x] `hashmap-str-tmpl.contains` 移除 `found = false`
- [x] `hashmap-str-tmpl.get` 移除 `result = nil`（含早退與未命中路徑）
- [x] `hashmap-str-tmpl.remove` 移除 `removed = false`
- [x] `hashmap-int-tmpl.*` 同步移除（contains/get/remove）
- [x] `hashmap-bool-tmpl.*` 同步移除（contains/get/remove）
- [x] 必要時 `result = nil; return` 改為裸 `return`
- [x] `./bin/no vet src/std/collection/map.no` 通過

### src/std/collection/static-hashmap.no
- [x] 三個 `static-hashmap-*-tmpl` 模板同步移除提前賦零值
- [x] `./bin/no vet src/std/collection/static-hashmap.no` 通過

### 其他 src/std 檔案
- [x] `src/std/collection/str-map.no` 移除提前賦零值（line 94, 109, 114, 125）
- [x] `src/std/collection/str-set.no` 移除提前賦零值（line 80, 97）
- [x] `src/std/set.no` 移除提前賦零值（line 57, 96）
- [x] `src/std/vec.no` 移除提前賦零值（line 150）
- [x] `src/std/encoding/pem.no` 移除提前賦零值（line 110）
- [x] grep 其他命中檔案並清理
- [x] `./bin/no vet src/std/...` 通過

### tests/ 與 bench/
- [x] 掃描所有測試與 bench 檔案，移除相同模式
- [x] `./bin/no vet tests/...` 通過（不回歸）

## 階段三：文件與 skills

- [x] `docs/` 新增「返回值變數延遲零值」章節
- [x] 說明：prologue 不賦零、返回時自動補零、option 預設 nil
- [x] 給出推薦寫法與反模式對比
- [x] `.trae/skills/nolang-syntax/SKILL.md` 補充子節
- [x] 包含 `contains`、`get`、`remove` 推薦寫法範例
- [x] 說明編譯器自動補零機制
- [x] `.agents/skills/debug-nolang/SKILL.md` 補充除錯提示
- [x] 說明返回值非預期零值時檢查遺漏賦值
- [x] 說明 `%__ret_init_bitmap` 的角色

## 階段四：驗證

- [x] `make no` 通過
- [x] `make lsp` 通過
- [x] `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過（除 pre-existing `TestLoadPackageTestDir`）
- [x] `./bin/no vet src/std/collection/map.no` 通過
- [x] `./bin/no vet src/std/collection/static-hashmap.no` 通過
- [x] `./bin/no vet tests/map-generics.no` 通過
- [x] `./bin/no vet tests/number-generic.no` 通過（無回歸）
- [x] 運行時運行時驗證：顯式賦值路徑返回正確非零值（`contains-test('a')` → 1）
- [x] 運行時驗證：未賦值路徑自動補零（`contains-test('b')` → 0）
- [x] 機制正確區分顯式賦值與未賦值路徑（IR 對比因無 `--emit-ir` 選項改以運行時驗證）
- [x] 若 `%data-len` pre-existing bug 已修復，`./bin/no build tests/map-generics.no` 通過

## Pre-existing 已知問題

- `%data-len` undefined value bug（`src/std/net/quic.no:354`）— 與本 Spec 無關，若仍存在則阻擋 `no build`/`no run` 驗證，但不影響 `no vet` 與單元測試
