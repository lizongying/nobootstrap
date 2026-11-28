# Tasks

實作順序分為四個階段：Lexer/Parser 基礎 → AST/Codegen → map.no 預設實作 → 切換機制與文件。

## 階段一：Lexer 與保留關鍵字

- [x] Task 1: 新增 `map` 保留關鍵字至 lexer
  - 在 `src/lexer/token.go` 新增 `MAP` TokenType
  - 在 `tokenNames` map 註冊 `MAP: "MAP"`
  - 在 `keywords` map 註冊 `"map": MAP`
  - 驗證：`go test ./lexer/` 通過

## 階段二：Parser AST 與語法解析

- [x] Task 2: 新增 MapType AST 節點
  - 在 `src/parser/ast.go` 新增 `MapType struct { Token; Key Type; Value Type }`
  - 實作 `typeNode()`、`Pos()`、`EndPos()`、`String()`（回傳 `"[K]V"`）
  - 註冊至 ast walker/dispatcher（如有）

- [x] Task 3: 新增 MapLiteral 與 MapPair AST 節點
  - `MapPair { Key Expression; Value Expression }`
  - `MapLiteral { Token; Pairs []MapPair; MapType *MapType }`
  - 實作 `Pos()`、`EndPos()`、`String()`

- [x] Task 4: 更新 parseTypeExpression 處理 MapType
  - 修改 `src/parser/parser.go` line 6105+ 的 `LBRACKET` case
  - 新增語意規則：辨識 `[K]V` 中 K 為型別 vs 數量
    - 整數字面量 → ArrayType
    - `?` 或空 → SliceType
    - 識別字為內建型別名（str, i64, u64, bool, byte, char, f64, f32, i32, i16, i8, u32, u16, u8）→ MapType
    - 識別字為已註冊 struct/enum/union alias 名稱 → MapType
    - 其他識別字 → ArrayType（保留 `[n]t` 行為）
  - 新增 `map` 關鍵字顯式形式：`map[K]V`

- [x] Task 5: 新增 parseMapLiteral 函式
  - 解析 `{ k1:v1, k2:v2 }` 字面量
  - 支援逗號或換行作為分隔
  - 綁定至變數宣告的 LetStatement

- [x] Task 6: 更新 parseIndexExpression 處理 map 索引
  - `m[key]` 讀取 → 編譯為 `m.get(key, found, result)`
  - `m[key] = val` 賦值 → 編譯為 `m.put(key, val, _)`
  - 透過左值型別檢查區分 arr/vec/str/map 索引

- [x] Task 7: 擴充 parser 測試
  - 在 `src/parser/parser_test.go` 新增測試：
    - `m [str]i64` 解析為 MapType
    - `m map[str]i64` 解析為 MapType
    - `[10]i64` 仍為 ArrayType
    - `[n]i64`（n 非型別）仍為 ArrayType
    - `{ 'a':0, 'b':1 }` 解析為 MapLiteral
  - 驗證：`go test ./parser/` 通過

## 階段三：LLVM Codegen

- [ ] Task 8: 新增 MapType 至 LLVM 型別映射
  - 修改 `src/build/llvm/type.go` 的 `mapToLLVMType`
  - `map[str]i64` → `%hashmap-str-i64`（自訂 struct 名）
  - 註冊 hashmap struct 定義至 generator

- [ ] Task 9: 產生 hashmap struct 定義
  - 在 generator 預掃描階段註冊所有用到的 `hashmap-K-V` struct
  - 欄位：`cap i64`、`size i64`、`keys *K`、`vals *V`、`occ *i64`、`buckets i64`
  - 或降階為既有 str-map/linked-hash-map 的 struct 定義

- [ ] Task 10: MapLiteral codegen
  - 修改 `src/build/llvm/expr.go`
  - 為每對 k:v 生成 `call void @hashmap-K-V.put(...)` 呼叫
  - 確保先呼叫 `init()` 再依序 `put()`

- [ ] Task 11: 變數宣告 codegen
  - 修改 `src/build/llvm/stmt.go`
  - `m [str]i64` → `alloca %hashmap-str-i64` + `call init()`
  - 處理 lifetime start/end

- [ ] Task 12: 索引運算 codegen
  - 修改 `src/build/llvm/expr.go` 與 `call.go`
  - `m[key]` 讀取 → 生成 `get` 呼叫 + zero-value fallback
  - `m[key] = val` → 生成 `put` 呼叫

## 階段四：map.no 預設實作

- [x] Task 13: 撰寫 `src/std/map/map.no` 核心 hashmap 實作
  - 定義 `hashmap` struct（泛型 `[K]V`）
  - 實作方法：`init`、`hash`、`put`、`get`、`contains`、`remove`、`len`、`clear`、`clone`、`for-each`
  - 對 int 鍵使用模數雜湊；對 str 鍵使用 FNV-1a；對 bool 鍵直接索引
  - 參考既有 `str-map.no`、`linked-hash-map.no` 的實作模式
  - 驗證：`./bin/no vet src/std/map/map.no` 通過

- [ ] Task 14: 提供型別特化版本
  - 為常見組合生成特化方法（如 `hashmap-str-i64`、`hashmap-i64-str`）
  - 利用既有 union monomorphization 機制（如 number.no 模式）
  - 確認 `map.impl = 'hashmap'` 時綁定至本檔案實作

## 階段五：實作切換與文件

- [ ] Task 15: 新增 map.impl 切換機制
  - 在 `src/build/pkg.go` 的 `CompilerOptions` 新增 `MapImpl string` 欄位
  - 支援原始檔頂層 `map.impl = 'tree-map'` 宣告
  - 預設值 `'hashmap'`
  - 切換時將 `m [K]V` 降階為對應的 `<impl>-K-V` struct

- [ ] Task 16: 撰寫整合測試
  - 建立 `tests/map.no`：
    - 字串鍵 put/get/remove
    - 整數鍵 put/get
    - 字面量初始化
    - for-each 迭代
    - 切換 `map.impl` 後行為一致
  - 驗證：`./bin/no build tests/map.no` 與執行結果正確

- [ ] Task 17: 更新文件
  - 更新 `src/std/types.no` 第 96-101 行說明新語法
  - 更新 `.agents/skills/nolang-syntax-reference/SKILL.md`（如適用）
  - 更新 `.agents/skills/debug-nolang/SKILL.md`（如適用）

## 階段六：最終驗證

- [ ] Task 18: 執行完整驗證
  - `make no` 通過
  - `make package` 產出 vsix
  - `go test ./parser/ ./fmt/ ./build/ ./lexer/` 通過
  - `./bin/no vet src/std/map/map.no` 通過
  - `./bin/no build tests/map.no` 通過
  - `./bin/no build tests/number-generic.no` 仍通過（無回歸）

# Task Dependencies

- Task 2, 3 可平行
- Task 4, 5, 6 依賴 Task 2, 3
- Task 7 依賴 Task 4, 5, 6
- Task 8, 9 依賴 Task 2
- Task 10, 11, 12 依賴 Task 8, 9
- Task 13 可與階段二、三平行
- Task 14 依賴 Task 13
- Task 15 依賴 Task 13
- Task 16 依賴所有前置任務
- Task 17 依賴 Task 13
- Task 18 依賴所有任務
