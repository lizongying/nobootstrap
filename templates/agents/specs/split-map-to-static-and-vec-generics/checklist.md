# Checklist

## 階段一：搬移舊實作

- [x] `src/std/collection/static-hashmap.no` 檔案已建立
- [x] 三個模板已搬移並重命名為 `static-hashmap-{cat}-tmpl`
- [x] 所有方法歸屬已同步改名（如 `static-hashmap-str-tmpl.put`）
- [x] 模板內部顯式呼叫（如有）已改名
- [x] FNV-1a 常量（`FNV-OFFSET`、`FNV-PRIME`）保留
- [x] 容量常數（`HASHMAP-STR-I64-CAP` 等）保留
- [x] 模板欄位保留固定容量（`[256]str` 等，未改為 vec）
- [x] `./bin/no vet src/std/collection/static-hashmap.no` 通過

## 階段二：新 map.no vec 模板

### hashmap-str-tmpl
- [x] struct 欄位為 `cap i64`、`size i64`、`keys []str`、`vals []v`、`occ []i64`（無固定陣列）
- [x] `init` 設 `cap=16`，以 `with-len(16)` 預分配三個 vec
- [x] `hash` 使用 FNV-1a，`idx = h & (.cap - 1)`
- [x] `str-eq` 保留字串相等比較
- [x] `put` 在 `size+1 > cap*3/4` 時觸發 `rehash(cap*2)`
- [x] `put` 線性探測記錄首個墓碑，未找到 key 時優先復用墓碑槽位
- [x] `get` 以 `occ != 0` 為繼續條件，跳過墓碑
- [x] `remove` 設 `occ[idx] = 2`，不清理 keys/vals
- [x] `clear` 重新分配 `occ` vec（`with-len(.cap)`），`size = 0`
- [x] `len` 回傳 `size`
- [x] `is-empty` 回傳 `size == 0`
- [x] `for-each` 遍歷 `occ == 1` 槽位
- [x] `rehash(new-cap)` 配置新 vec、遷移 `occ==1` 條目、更新 `cap`

### hashmap-int-tmpl
- [x] struct 欄位為 `cap i64`、`size i64`、`keys []k`、`vals []v`、`occ []i64`
- [x] `init` 設 `cap=16`，以 `with-len(16)` 預分配三個 vec
- [x] `hash` 使用 `key & (.cap - 1)`（位元遮罩）
- [x] `put`/`get`/`remove` 與 str 模板同邏輯，鍵比較用 `==`
- [x] `rehash` 同 str 模板邏輯
- [x] 無 `str-eq` 方法（int 用 `==`）

### hashmap-bool-tmpl
- [x] struct 欄位為 `cap i64`、`size i64`、`keys []bool`、`vals []v`、`occ []i64`
- [x] `init` 設 `cap=2`，以 `with-len(2)` 預分配三個 vec
- [x] `hash` 直接索引（true→1，false→0）
- [x] `put` 直接索引插入或更新，不擴容
- [x] `get`/`contains`/`remove`/`clear`/`len`/`is-empty`/`for-each` 邏輯正確
- [x] **無 `rehash` 方法**

### 檔案清理
- [x] `map.no` 不含舊固定容量模板（`hashmap-str-i64` 等具體 struct 不應存在）
- [x] `map.no` 僅含三個新 vec 模板與必要常量
- [x] FNV-1a 常量保留（str 模板使用）
- [x] `./bin/no vet src/std/collection/map.no` 通過

## 階段三：codegen 相容性

- [x] `emitStructFieldsFree` 對新 map 結構（含 `[]str`/`[]v`/`[]i64` 欄位）正確釋放
- [x] `emitDeepContainerFree` 對 vec 欄位的 heap-owning 元素（str-long/vec/struct）遞迴釋放
- [x] map 變數離開作用域時，三個 vec 欄位的 data buffer 均被釋放
- [x] 無 double-free、無記憶體洩漏
- [x] `MapLiteral` 仍生成 `init` + 多個 `put` 呼叫
- [x] `put` 觸發 `rehash` 時 LLVM IR 正確生成 vec 重分配與遷移
- [x] `go test ./build/llvm/` 通過
- [x] `./bin/no vet tests/map-generics.no` 通過（既有測試不回歸）

## 階段四：整合測試與回歸

- [x] `tests/map-generics.no` 新增動態成長測試（插入 > 16 條，驗證 rehash）
- [x] 新增刪除 + 再插入測試（墓碑復用 + 擴容交互）
- [x] 新增 `m [str]vec` 容器值測試（深拷貝與釋放）
- [x] 保留既有測試（str/int/bool 鍵 CRUD、字面量、非預設組合）
- [x] `make no` 通過
- [x] `make lsp` 通過
- [x] `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過
- [x] `./bin/no vet src/std/collection/map.no` 通過
- [x] `./bin/no vet src/std/collection/static-hashmap.no` 通過
- [x] `./bin/no vet tests/map-generics.no` 通過
- [x] `./bin/no vet tests/number-generic.no` 通過（無回歸）
- [ ] 若 `%data-len` pre-existing bug 已修復，`./bin/no build tests/map-generics.no` 通過且輸出符合預期（屬 pre-existing quic.no 問題，不在本 Spec 範圍）

## Pre-existing 已知問題

- `%data-len` undefined value bug（`src/std/net/quic.no:354`）— 與本 Spec 無關，若仍存在則阻擋 `no build`/`no run` 驗證，但不影響 `no vet` 與單元測試
