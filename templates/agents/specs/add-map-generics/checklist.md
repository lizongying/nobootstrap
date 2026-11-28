# Checklist

## Parser 泛型註解
- [x] `#{generic=[K,V]}` 註解可被解析為型別參數列表
- [x] 註解正確附加至緊隨其後的 `StructDefinition`
- [x] 註解正確附加至緊隨其後的方法 `LetStatement`
- [x] `StructDefinition` 攜帶 `GenericParams` 資訊
- [x] `go test ./parser/` 通過且無回歸

## 轉譯器泛型 Struct 特化
- [x] `collectMapTypeUsages` 掃描變數宣告中的 MapType
- [x] `collectMapTypeUsages` 掃描函式參數中的 MapType
- [x] `collectMapTypeUsages` 掃描函式回傳值中的 MapType
- [x] `collectMapTypeUsages` 掃描 struct 欄位中的 MapType
- [x] `collectMapTypeUsages` 對 (K,V) 組合去重
- [x] `keyCategory` 正確分類 str 鍵
- [x] `keyCategory` 正確分類所有整數鍵（i8/i16/i32/i64/u8/u16/u32/u64）
- [x] `keyCategory` 正確分類 bool 鍵
- [x] `keyCategory` 對不支援的鍵型別報編譯錯誤
- [x] `specializeGenericStruct` 生成正確的 struct 名（`hashmap-{K}-{V}`）
- [x] `specializeGenericStruct` 替換欄位型別中的 K、V
- [x] `specializeGenericStruct` 替換方法簽名中的 K、V
- [x] `specializeGenericStruct` 替換方法體中的 K、V
- [x] `specializeGenericStruct` 對 str 模板僅替換 V（K 固定 str）
- [x] `specializeGenericStruct` 對 bool 模板僅替換 V（K 固定 bool）
- [x] `specializeGenericStruct` 重寫方法體內模板方法呼叫為具體方法名
- [x] `monomorphizeGenericStructs` 收集泛型模板 struct 與方法
- [x] `monomorphizeGenericStructs` 從 program 移除原始模板定義
- [x] `monomorphizeGenericStructs` 生成的 statements 附加至 program
- [x] `monomorphizeGenericStructs` 在 `monomorphizeGenerics` 之後執行
- [x] `monomorphizeGenericStructs` 在 `monomorphizeUnions` 之前執行
- [x] 生成的 struct 定義可被 codegen `collectStructTypeFields` 收集
- [x] `go test ./build/` 通過

## map.no 泛型模板
- [x] `hashmap-str-tmpl` struct 定義使用 `-tmpl` 後綴（等同 `#{generic=[V]}`）
- [x] `hashmap-str-tmpl` 欄位 `keys [256]str`、`vals [256]V`
- [x] `hashmap-str-tmpl.hash` 使用 FNV-1a 雜湊
- [x] `hashmap-str-tmpl` 方法齊全：init/hash/str-eq/put/get/contains/remove/clear/len/is-empty/for-each
- [x] `hashmap-int-tmpl` struct 定義使用 `-tmpl` 後綴（等同 `#{generic=[K,V]}`）
- [x] `hashmap-int-tmpl` 欄位 `keys [256]K`、`vals [256]V`
- [x] `hashmap-int-tmpl.hash` 使用模數雜湊 `key & (cap-1)`
- [x] `hashmap-int-tmpl` 方法齊全
- [x] `hashmap-bool-tmpl` struct 定義使用 `-tmpl` 後綴（等同 `#{generic=[V]}`）
- [x] `hashmap-bool-tmpl` 欄位 `keys [2]bool`、`vals [2]V`
- [x] `hashmap-bool-tmpl.hash` 使用直接 0/1 索引
- [x] `hashmap-bool-tmpl` 方法齊全
- [x] 舊的三份具體實作已移除
- [x] FNV-1a 常量保留
- [x] `./bin/no vet src/std/map/map.no` 通過

## 整合測試
- [x] `tests/map-generics.no` 涵蓋 str 鍵 CRUD
- [x] 涵蓋 int 鍵 CRUD（i64 與 i32）
- [x] 涵蓋 bool 鍵 CRUD
- [x] 涵蓋 str→str 組合
- [x] 涵蓋非預設組合（如 str→bool、u8→i64）
- [x] 涵蓋字面量初始化 `{ 'a':1, 'b':2 }`
- [ ] 涵蓋 for-each 迭代（map.no 的 for-each 實作僅覆寫最後一筆，非回呼式，暫不測試）
- [x] `collectMapTypeUsages` 收集到全部 7 組 (K,V) pairs（已驗證）
- [ ] `./bin/no build tests/map-generics.no` 通過（被 pre-existing `%data-len` bug 阻擋）
- [ ] 執行輸出符合預期（被 pre-existing `%data-len` bug 阻擋）

## 回歸驗證
- [x] `make no` 通過
- [x] `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過
- [x] `./bin/no vet src/std/map/map.no` 通過
- [ ] 既有使用 map 的程式（http.no 等）仍正常編譯（被 pre-existing `%data-len` bug 阻擋）
- [x] `./bin/no vet tests/number-generic.no` 通過（無回歸）

## Pre-existing 已知問題
- `%data-len` undefined value bug（`src/std/net/quic.no:354`）— 變數在 match arm 內宣告但 codegen 未生成 alloca，導致所有 `no run`/`no build` 失敗。此問題與 map 泛型無關，git stash 驗證確認為 pre-existing。
