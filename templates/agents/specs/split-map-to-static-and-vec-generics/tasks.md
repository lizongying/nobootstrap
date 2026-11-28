# Tasks

實作分為四個階段：搬移舊實作 → 撰寫新 vec 模板 → 驗證 codegen 相容性 → 整合測試。

## 階段一：搬移舊實作至 static-hashmap.no

- [x] Task 1: 建立 `src/std/collection/static-hashmap.no`
  - 將 `src/std/collection/map.no` 的目前內容完整複製到 `src/std/collection/static-hashmap.no`
  - 模板重命名：`hashmap-str-tmpl` → `static-hashmap-str-tmpl`、`hashmap-int-tmpl` → `static-hashmap-int-tmpl`、`hashmap-bool-tmpl` → `static-hashmap-bool-tmpl`
  - 方法歸屬同步改名（如 `hashmap-str-tmpl.init` → `static-hashmap-str-tmpl.init`，所有方法均需處理）
  - 模板內部方法呼叫處同步改名（如 `.hash(key)` 內部呼叫仍為 self method，無需改；但若有顯式呼叫 `hashmap-str-tmpl.xxx` 形式需改為 `static-hashmap-str-tmpl.xxx`）
  - FNV-1a 常量（`FNV-OFFSET`、`FNV-PRIME`）與容量常數（`HASHMAP-STR-I64-CAP` 等）保留
  - 模板欄位保留固定容量（`[256]str`、`[256]v`、`[256]i64` 等，不變）
  - 驗證：`./bin/no vet src/std/collection/static-hashmap.no` 通過（模板本身語法正確，不會被自動特化）

## 階段二：重寫 map.no 為 vec 泛型模板

- [x] Task 2: 撰寫 `hashmap-str-tmpl`（str 鍵，vec 欄位，`#{generic=[V]}` 等價的 `-tmpl` 後綴）
  - struct：`cap i64`、`size i64`、`keys []str`、`vals []v`、`occ []i64`
  - `init`：`cap = 16`、`size = 0`、`keys = []str.with-len(16)`、`vals = []v.with-len(16)`、`occ = []i64.with-len(16)`（依賴 with-len 的 zeroinitializer）
  - `hash`：FNV-1a 字串雜湊，`idx = h & (.cap - 1)`
  - `str-eq`：字串相等比較（保留舊邏輯）
  - `put`：檢查 `size+1 > cap*3/4` → 呼叫 `rehash(cap*2)`；線性探測，記錄首個墓碑；插入新 key 或更新既有 key
  - `get`：`size == 0` 早退；線性探測，`occ != 0` 為繼續條件，跳過墓碑
  - `contains`：基於 `get` 結果
  - `remove`：`occ[idx] = 2`（墓碑），`size` 減 1
  - `clear`：重置 `occ` 全為 0（透過 `occ = []i64.with-len(.cap)` 重新分配）、`size = 0`
  - `len`、`is-empty`：基於 `size`
  - `for-each`：遍歷 `occ == 1` 槽位，寫入鍵值參數
  - `rehash`：配置新 vec（new-cap=cap*2），遷移 `occ==1` 條目，更新 `cap`
  - 驗證：`./bin/no vet src/std/collection/map.no` 通過

- [x] Task 3: 撰寫 `hashmap-int-tmpl`（int 鍵，vec 欄位，`-tmpl` 後綴）
  - struct：`cap i64`、`size i64`、`keys []k`、`vals []v`、`occ []i64`
  - `init`：`cap = 16`、`size = 0`、`keys = []k.with-len(16)`、`vals = []v.with-len(16)`、`occ = []i64.with-len(16)`
  - `hash`：`idx = key & (.cap - 1)`（位元遮罩，k 為整數型別）
  - `put`/`get`/`contains`/`remove`/`clear`/`len`/`is-empty`/`for-each`/`rehash`：與 str 模板同邏邏輯，鍵比較用 `==`
  - 驗證：`./bin/no vet src/std/collection/map.no` 通過

- [x] Task 4: 撰寫 `hashmap-bool-tmpl`（bool 鍵，vec 欄位，`-tmpl` 後綴，無 rehash）
  - struct：`cap i64`、`size i64`、`keys []bool`、`vals []v`、`occ []i64`
  - `init`：`cap = 2`、`size = 0`、`keys = []bool.with-len(2)`、`vals = []v.with-len(2)`、`occ = []i64.with-len(2)`
  - `hash`：`key == true -> idx = 1`、`-> idx = 0`（直接索引）
  - `put`：`occ[idx] == 1` → 更新 vals，`is-new = false`；否則插入，`is-new = true`（不擴容）
  - `get`/`contains`/`remove`/`clear`/`len`/`is-empty`/`for-each`：與舊邏輯一致，但欄位為 vec
  - **無 `rehash` 方法**（bool 鍵固定 2 槽）
  - 驗證：`./bin/no vet src/std/collection/map.no` 通過

- [x] Task 5: 清除舊內容
  - 確認 `src/std/collection/map.no` 僅含新的 vec 模板與必要的常量
  - 不含舊的固定容量 struct 定義或方法
  - FNV-1a 常量（`FNV-OFFSET`、`FNV-PRIME`）保留（新 str 模板仍需使用）
  - 容量常數（`HASHMAP-STR-I64-CAP` 等）若新模板不再使用則移除
  - 驗證：`./bin/no vet src/std/collection/map.no` 通過

## 階段三：codegen 相容性驗證

- [x] Task 6: 驗證 vec 欄位 codegen 路徑
  - 確認 `emitStructFieldsFree` 對新 map 結構（含 `[]str`/`[]v`/`[]i64` 欄位）能正確釋放
  - 確認 `emitStructFieldDataFree` / `emitDeepContainerFree` 對 vec 欄位的處理涵蓋所有鍵/值型別組合（特別是 str-long 元素、struct 元素）
  - 若既有路徑不足，修補 `src/build/llvm/stmt.go` 對應函式（優先採用既有 vec 欄位釋放放邏輯，參考 stack/deque/heap 等 struct）
  - 驗證：`go test ./build/llvm/` 通過

- [x] Task 7: 驗證 MapLiteral 與 MapType codegen
  - 確認 `MapLiteral`（`m [str]i64 = { 'a': 1, 'b': 2 }`）仍生成 `init` + 多個 `put` 呼叫
  - 確認 `put` 觸發 `rehash` 時，LLVM IR 正確生成 vec 重新分配與資料遷移
  - 確認 map 變數離開作用域時，三個 vec 欄位的 data buffer 均被釋放
  - 驗證：`./bin/no vet tests/map-generics.no` 通過（既有測試不回歸）

## 階段四：整合測試與回歸驗證

- [x] Task 8: 擴充 `tests/map-generics.no` 驗證動態成長
  - 新增測試：插入超過初始容量（16）的條目（如 50 條 str→i64），驗證 rehash 後所有資料可透過 `get` 找回
  - 新增測試：插入 + 刪除 + 再插入，驗證墓碑復用與擴容交互正確
  - 新增測試：`m [str]vec`（容器值）插入與讀取，驗證深拷貝與釋放
  - 保留既有測試（str/int/bool 鍵 CRUD、字面量初始化、非預設組合如 str→bool）
  - 驗證：`./bin/no vet tests/map-generics.no` 通過

- [x] Task 9: 回歸驗證
  - `make no` 通過
  - `make lsp` 通過
  - `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過
  - `./bin/no vet src/std/collection/map.no` 通過
  - `./bin/no vet src/std/collection/static-hashmap.no` 通過
  - `./bin/no vet tests/map-generics.no` 通過
  - `./bin/no vet tests/number-generic.no` 通過（無回歸）
  - 若 `%data-len` pre-existing bug 已修復，執行 `./bin/no build tests/map-generics.no` 並驗證輸出

# Task Dependencies

- Task 1 獨立（搬移舊檔案）
- Task 2, 3, 4 可平行（三類模板獨立，但建議先完成 Task 2 作為參考實作）
- Task 5 依賴 Task 2, 3, 4（模板完成後清除舊內容）
- Task 6 依賴 Task 5（新 map.no 完成後驗證 codegen）
- Task 7 依賴 Task 6（codegen 路徑確認後驗證 MapLiteral）
- Task 8 依賴 Task 7（編譯通過後擴充測試）
- Task 9 依賴 Task 8（測試通過後回歸驗證）
