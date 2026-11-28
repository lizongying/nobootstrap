# Checklist

## Lexer
- [ ] `map` 已加入 `src/lexer/token.go` 的 `keywords` map
- [ ] 新增 `MAP` TokenType 已註冊至 `tokenNames`
- [ ] `go test ./lexer/` 通過且無回歸

## AST
- [ ] `MapType` 節點已定義於 `src/parser/ast.go`，含 `Key`、`Value` 欄位
- [ ] `MapType.String()` 回傳 `[K]V` 格式
- [ ] `MapLiteral` 與 `MapPair` 節點已定義
- [ ] AST walker/dispatcher 已註冊新節點型別

## Parser
- [ ] `parseTypeExpression` 對 `LBRACKET` case 套用語意消歧義規則
- [ ] 內建型別名（str, i64, u64, bool 等）作為鍵 → MapType
- [ ] 已註冊 struct/enum/union alias 作為鍵 → MapType
- [ ] 整數字面量作為大小 → ArrayType（保留行為）
- [ ] 非型別識別字作為大小 → ArrayType（保留 `[n]t` 行為）
- [ ] `map[K]V` 顯式形式支援
- [ ] `parseMapLiteral` 支援逗號與換行分隔
- [ ] `parseMapLiteral` 支援空字面量 `{}`
- [ ] `parseIndexExpression` 對 MapType 左值生成 map-get/map-put
- [ ] `src/parser/parser_test.go` 新增測試覆蓋以上情境
- [ ] `go test ./parser/` 通過

## LLVM Codegen
- [ ] `mapToLLVMType` 支援 `MapType` → `%hashmap-K-V`
- [ ] generator 預掃描階段註冊所有 `hashmap-K-V` struct 定義
- [ ] MapLiteral codegen 依序生成 `init` + `put` 呼叫
- [ ] MapType 變數宣告生成 `alloca` + `lifetime.start` + `init`
- [ ] `m[key]` 讀取 codegen 生成 `get` 呼叫
- [ ] `m[key] = val` 賦值 codegen 生成 `put` 呼叫
- [ ] `go test ./build/` 通過

## map.no 預設實作
- [ ] `src/std/map/map.no` 定義 `hashmap` 泛型 struct
- [ ] 實作 `init` 方法
- [ ] 實作 `hash` 方法（支援 str/int/bool 鍵）
- [ ] 實作 `put` 方法（含線性探測）
- [ ] 實作 `get` 方法
- [ ] 實作 `contains` 方法
- [ ] 實作 `remove` 方法
- [ ] 實作 `len` 方法
- [ ] 實作 `clear` 方法
- [ ] 實作 `clone` 方法
- [ ] 實作 `for-each` 方法
- [ ] `./bin/no vet src/std/map/map.no` 通過

## 實作切換
- [ ] `src/build/pkg.go` 的 `CompilerOptions` 新增 `MapImpl string` 欄位
- [ ] 支援 `package.jsonc` 的 `compiler.map-impl` 設定
- [ ] 支援原始檔頂層 `map.impl = 'tree-map'` 宣告
- [ ] 預設值為 `'hashmap'`
- [ ] 切換後 `m [K]V` 正確降階為對應實作 struct

## 測試
- [ ] `tests/map.no` 涵蓋字串鍵 CRUD
- [ ] 涵蓋整數鍵 CRUD
- [ ] 涵蓋字面量初始化
- [ ] 涵蓋 for-each 迭代
- [ ] 涵蓋 map.impl 切換
- [ ] `./bin/no build tests/map.no` 通過
- [ ] 執行輸出符合預期

## 文件
- [ ] `src/std/types.no` 第 96-101 行更新為新語法說明
- [ ] 相關 SKILL.md 已更新（如適用）

## 回歸驗證
- [ ] `make no` 通過
- [ ] `make package` 產出 vsix
- [ ] `go test ./parser/ ./fmt/ ./build/ ./lexer/` 全部通過
- [ ] `./bin/no build tests/number-generic.no` 通過（無回歸）
- [ ] `./bin/no build src/tmp/test-match-brace.no` 通過（無回歸）
- [ ] `./bin/no build src/std/net/sse.no` 通過（無回歸）
- [ ] 既有使用 `map` 作為變數名的程式碼已被掃描並更名（如有）
