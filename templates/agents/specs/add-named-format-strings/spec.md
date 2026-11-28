# 具名格式化字串 Spec

## Why
Nolang 現行的 `print`/`printf`/`eprint`/`eprintf`/`sprintf` 採用 C 風格 `%s`/`%lld`/`%g` 格式說明符，透過 libc 的 `@printf`/`@sprintf`/`@fprintf` 實現。此方案存在以下問題：
1. 依賴 libc，降低跨平台一致性（Windows/macOS/Linux 行為差異、`@__stderrp` vs `@stderr` 等特殊處理）
2. 無真正編譯期驗證——`call_stdlib.go:165-184` 僅在 LLVM 程式碼生成階段以 `panic` 檢查參數數量，不檢查類型，不報告行列位置，未整合至 LSP `VetFile` 流水線
3. C 風格位置參數容易出錯（索引錯位、類型不匹配）
4. 無法直接引用作用域中的變量名，需手動維護參數順序

本規格引入 Python/Rust 風格的具名格式化字串 `print('編號 {id:06} 金額 {money:.2f}')`，在編譯期解析格式字串、驗證變量引用與類型/說明符相容性，並將輸出路由至既有的 `io.out`/`io.err`/`io.outln`/`io.errln`（基於 `write` 系統呼叫，無 libc 依賴）。

## What Changes
- **BREAKING**：`print`/`printf`/`eprint`/`eprintf`/`sprintf` 不再接受 C 風格 `%s`/`%lld`/`%g` 說明符，不再接受變長位置參數；簽名改為單一 `str` 參數
- 新增 `{name:spec}` 具名格式化字串語法，應用於 `print`/`printf`/`eprint`/`eprintf`/`sprintf` 的字串字面量首參
- 支援常用格式說明符：對齊（`<`/`>`/`=`/`^`）、填充、寬度、精度、`0` 零填充、`#` 替代形式、符號（`+`/`-`/空格）、類型（`d`/`b`/`o`/`x`/`X`/`c`/`e`/`E`/`f`/`F`/`g`/`G`/`s`/`%`）
- 編譯期驗證：解析格式字串、驗證變量存在、驗證類型/說明符相容性、報告帶檔案/行/列的錯誤，整合至 `VetFile` 流水線與 `no vet`/`no run`
- `print`/`printf`/`eprint`/`eprintf` 輸出路由至 `io.outln`/`io.out`/`io.errln`/`io.err`（基於 `write` 系統呼叫）
- `sprintf` 返回格式化後的字串，無副作用
- 在 `src/std/fmt.no` 與 `src/std/str.no` 中以純 Nolang 實現整數/浮點數/字串/布林格式化輔助函數，包含 f64 固定點、科學記號、通用格式（不再依賴 libc sprintf）
- 移除 `decl.go` 中 `@printf`/`@sprintf`/`@fprintf` 宣告與 `@__stderrp`/`@stderr` 全域載入
- 移除 `call_stdlib.go` 中所有類型特化列印變體（`print-i64`/`println-i64`/`print-f64`/`println-f64`/`print-byte`/`print-char`/`print-hex*`/`print-bool`/`println-bool`/`println-empty` 等）
- 遷移 `src/std`、`tests`、`bench` 至新格式化字串語法
- 更新文件（`docs/docs/std/overview.md`、`docs/docs/lang/str.md`、`docs/docs/lang/syntax.md`、英文鏡像）與 skills（`.agents/skills/nolang-syntax/SKILL.md`）
- 確保 `io.outln`/`io.errln` 跨平台相容（Windows `_write` vs Unix `write`，已由 `decl.go:521-526` 平台分支處理，需補測試）

## Impact
- Affected specs:
  - `replace-libc-with-nolang`（整數轉字串已遷移，本規格完成浮點數轉字串與列印家族的 libc 移除）
  - `fix-libc-cross-platform-compat`（跨平台 libc 相容性，本規格移除列印相關 libc 依賴）
- Affected code:
  - `src/builtin/fmt.go` — 列印家族內建註冊，簽名改為單一 `str` 參數
  - `src/build/llvm/call_stdlib.go` — `callFmt` 重寫為字串拼接 + io 路由，移除類型特化變體
  - `src/build/llvm/decl.go` — 移除 `@printf`/`@sprintf`/`@fprintf`/`@__stderrp`/`@stderr`/`loadStderr`/`@.str.true`/`@.str.false` 相關宣告
  - `src/parser/format_spec.go`（新增）— 格式說明符詞法/語法解析器
  - `src/build/transpiler.go` — 新增 `ValidatePrintFormat`，加入 `VetFile` 流水線
  - `src/lsp/vet.go` — `VetFile` 註冊 `ValidatePrintFormat`
  - `src/std/fmt.no` — 實現 `fmt-int`/`fmt-f64`/`fmt-str`/`fmt-bool`/`fmt-apply-spec` 等純 Nolang 輔助函數
  - `src/std/str.no` — 新增 f64 轉字串（固定點、科學記號、通用）的純 Nolang 實現
  - `src/std/io.no` — 確認 `io.out`/`io.err`/`io.outln`/`io.errln` 跨平台正確性
  - `tests/test-print-format.no`（新增）— 格式化字串系統化測試
  - `bench/`、`/Users/lizongying/IdeaProjects/benchmarks-no/benchmarks/` — 遷移至新語法
  - `docs/docs/std/overview.md`、`docs/docs/lang/str.md`、`docs/docs/lang/syntax.md`、`docs/i18n/en/...`
  - `.agents/skills/nolang-syntax/SKILL.md`

## ADDED Requirements

### Requirement: 具名格式化字串語法
系統 SHALL 在 `print`/`printf`/`eprint`/`eprintf`/`sprintf` 的字串字面量首參中支持 `{name[:spec]}` 替換欄位語法，其中 `name` 為當前作用域中可見的變量標識符，`spec` 為可選的格式說明符。

#### 格式說明符語法
```
replacement_field ::= "{" name [":" format_spec] "}"
name              ::= identifier
format_spec       ::= [[fill]align][sign]["#"]["0"][width][grouping_option]["." precision][type]
fill              ::= <any character other than "{" or "}">
align             ::= "<" | ">" | "=" | "^"
sign              ::= "+" | "-" | " "
width             ::= digit+
grouping_option   ::= "_" | ","
precision         ::= digit+
type              ::= "b" | "c" | "d" | "e" | "E" | "f" | "F" | "g" | "G" | "o" | "s" | "x" | "X" | "%"
```

轉義規則：`{{` 表示字面量 `{`，`}}` 表示字面量 `}`。

#### 支持的類型說明符
| 類型 | 適用類型 | 行為 |
|------|----------|------|
| `d` | 整數 | 十進制整數（整數預設） |
| `b` | 整數 | 二進制 |
| `o` | 整數 | 八進制 |
| `x` / `X` | 整數 | 十六進制（小寫/大寫） |
| `c` | 整數 | 字元（Unicode 碼點轉字元） |
| `e` / `E` | 浮點數 | 科學記號（小寫/大寫 e） |
| `f` / `F` | 浮點數 | 固定點 |
| `g` / `G` | 浮點數 | 通用格式（浮點數預設） |
| `s` | 字串 | 字串（字串預設） |
| `%` | 浮點數 | 百分比（乘 100 後加 `%`） |

#### Scenario: 基本具名替換
- **WHEN** 執行 `id = 42; print('編號 {id}')`
- **THEN** 輸出 `編號 42\n`

#### Scenario: 零填充整數
- **WHEN** 執行 `id = 42; print('編號 {id:06}')`
- **THEN** 輸出 `編號 000042\n`

#### Scenario: 固定點浮點數
- **WHEN** 執行 `money = 3.14159; print('金額 {money:.2f}')`
- **THEN** 輸出 `金額 3.14\n`

#### Scenario: 多變量混合
- **WHEN** 執行 `id = 42; money = 99.5; print('編號 {id:06} 金額 {money:.2f}')`
- **THEN** 輸出 `編號 000042 金額 99.50\n`

#### Scenario: 十六進制
- **WHEN** 執行 `v = 255; printf('{v:x}')`
- **THEN** 輸出 `ff`（無換行）

#### Scenario: 替代形式
- **WHEN** 執行 `v = 255; printf('{v:#x}')`
- **THEN** 輸出 `0xff`

#### Scenario: 對齊與填充
- **WHEN** 執行 `name = 'abc'; printf('[{name:>10}]')`
- **THEN** 輸出 `[       abc]`

#### Scenario: 字面量大括號轉義
- **WHEN** 執行 `printf('{{literal}}')`
- **THEN** 輸出 `{literal}`

#### Scenario: sprintf 返回格式化字串
- **WHEN** 執行 `id = 42; s = sprintf('id={id:04}'); print(s)`
- **THEN** 輸出 `id=0042\n`

#### Scenario: 科學記號
- **WHEN** 執行 `v = 12345.678; printf('{v:.2e}')`
- **THEN** 輸出 `1.23e+04`

#### Scenario: 百分比
- **WHEN** 執行 `v = 0.875; printf('{v:.1%}')`
- **THEN** 輸出 `87.5%`

### Requirement: 純 Nolang 格式化輔助函數
系統 SHALL 在 `src/std/fmt.no` 與 `src/std/str.no` 中以純 Nolang 實現以下格式化輔助函數，不依賴 libc：

- `fmt-int(v i64, spec str) str` — 整數格式化（支援 `d`/`b`/`o`/`x`/`X`/`c` 類型、寬度、填充、對齊、符號、`#` 替代形式）
- `fmt-uint(v u64, spec str) str` — 無號整數格式化
- `fmt-f64(v f64, spec str) str` — 浮點數格式化（支援 `e`/`E`/`f`/`F`/`g`/`G`/`%` 類型、精度、寬度、填充、對齊、符號）
- `fmt-str(s str, spec str) str` — 字串格式化（支援寬度、對齊、填充、精度截斷）
- `fmt-bool(b bool, spec str) str` — 布林格式化（`true`/`false`，支援寬度、對齊）
- `fmt-apply-spec(s str, spec str, is-num bool) str` — 應用寬度/對齊/填充至已轉換的字串

#### Scenario: 整數轉二進制
- **WHEN** 調用 `fmt-int(10, 'b')`
- **THEN** 返回 `"1010"`

#### Scenario: 浮點數固定點
- **WHEN** 調用 `fmt-f64(3.14159, '.2f')`
- **THEN** 返回 `"3.14"`

#### Scenario: 浮點數科學記號
- **WHEN** 調用 `fmt-f64(12345.678, '.2e')`
- **THEN** 返回 `"1.23e+04"`

#### Scenario: 負數零填充
- **WHEN** 調用 `fmt-int(-42, '06')`
- **THEN** 返回 `"-00042"`

#### Scenario: 字串右對齊
- **WHEN** 調用 `fmt-str('abc', '>10')`
- **THEN** 返回 `"       abc"`

### Requirement: f64 轉字串純 Nolang 實現
系統 SHALL 在 `src/std/str.no` 中以純 Nolang 實現 f64 轉字串，涵蓋固定點、科學記號、通用格式，正確處理符號、特殊值（NaN/Inf）、精度，不再依賴 libc `sprintf` 的 `%g`/`%e`/`%f`。

#### Scenario: 固定點預設精度
- **WHEN** 調用 `f64-to-str-fixed(3.14159, 6)`
- **THEN** 返回 `"3.141590"`

#### Scenario: 科學記號
- **WHEN** 調用 `f64-to-str-sci(12345.678, 2)`
- **THEN** 返回 `"1.23e+04"`

#### Scenario: 負零
- **WHEN** 調用 `f64-to-str-fixed(-0.0, 2)`
- **THEN** 返回 `"-0.00"`

#### Scenario: NaN 與 Inf
- **WHEN** 調用 `f64-to-str-general(nan, 6)`
- **THEN** 返回 `"nan"`
- **WHEN** 調用 `f64-to-str-general(inf, 6)`
- **THEN** 返回 `"inf"`

### Requirement: 編譯期格式字串驗證
系統 SHALL 在編譯期（LSP `VetFile`、`no vet`、`no run`）對 `print`/`printf`/`eprint`/`eprintf`/`sprintf` 的字串字面量首參執行格式字串驗證，新增 `ValidatePrintFormat` 函數並註冊至 `VetFile` 流水線。

驗證規則：
1. 若首參為字串字面量且含 `{name[:spec]}` 模式，觸發格式驗證
2. 解析所有替換欄位，驗證 `name` 在當前作用域可見
3. 驗證 `spec` 符合格式說明符語法
4. 驗證變量類型與說明符類型相容（如 `:f` 僅適用浮點數，`:d` 僅適用整數，`:s` 僅適用字串）
5. 驗證大括號配對（`{` 必須有匹配的 `}`，`{{`/`}}` 為轉義）
6. 錯誤以 `ValidateResult`（含 File/Line/Column/Severity/Source/Message）形式回報，Source 為 `"nolang-format-checker"`

#### Scenario: 未定義變量
- **WHEN** 編譯 `print('{undefined_var}')`
- **THEN** 報告 error：`undefined variable 'undefined_var' in format string`，附行列位置

#### Scenario: 類型不匹配
- **WHEN** 編譯 `id = 42; print('{id:.2f}')`（id 為 i64）
- **THEN** 報告 error：`format spec '.2f' requires float type, got i64`

#### Scenario: 無效說明符
- **WHEN** 編譯 `id = 42; print('{id:abc}')`
- **THEN** 報告 error：`invalid format spec 'abc'`

#### Scenario: 未配對大括號
- **WHEN** 編譯 `print('{id')`
- **THEN** 報告 error：`unmatched '{' in format string`

#### Scenario: 空變量名
- **WHEN** 編譯 `print('{:06}')`
- **THEN** 報告 error：`empty variable name in format string`

#### Scenario: 合法格式字串
- **WHEN** 編譯 `id = 42; money = 3.14; print('{id:06} {money:.2f}')`
- **THEN** 無錯誤，正常編譯

#### Scenario: 非字面量首參跳過驗證
- **WHEN** 編譯 `s = get-fmt(); print(s)`（s 為動態字串）
- **THEN** 不觸發格式驗證，按普通字串輸出

### Requirement: 列印家族輸出路由至 io 模組
系統 SHALL 將 `print`/`printf`/`eprint`/`eprintf` 的輸出路由至 `io.outln`/`io.out`/`io.errln`/`io.err`，不再直接調用 libc `@printf`/`@fprintf`。`sprintf` 返回格式化字串，不產生副作用輸出。

#### Scenario: print 路由至 io.outln
- **WHEN** 執行 `print('hello')`
- **THEN** 等同於 `io.outln('hello')`，輸出 `hello\n` 至 stdout

#### Scenario: printf 路由至 io.out
- **WHEN** 執行 `printf('hello')`
- **THEN** 等同於 `io.out('hello')`，輸出 `hello` 至 stdout（無換行）

#### Scenario: eprint 路由至 io.errln
- **WHEN** 執行 `eprint('error')`
- **THEN** 等同於 `io.errln('error')`，輸出 `error\n` 至 stderr

#### Scenario: eprintf 路由至 io.err
- **WHEN** 執行 `eprintf('error')`
- **THEN** 等同於 `io.err('error')`，輸出 `error` 至 stderr（無換行）

## MODIFIED Requirements

### Requirement: print/printf/eprint/eprintf/sprintf 內建函數簽名
列印家族內建函數 SHALL 改為接受單一 `str` 參數（格式字串），不再接受變長位置參數。格式處理僅在首參為字串字面量且含 `{name[:spec]}` 模式時觸發；否則將字串原樣輸出。

- `print(s str)` — 輸出至 stdout 並換行（路由 `io.outln`）
- `printf(s str)` — 輸出至 stdout 不換行（路由 `io.out`）
- `eprint(s str)` — 輸出至 stderr 並換行（路由 `io.errln`）
- `eprintf(s str)` — 輸出至 stderr 不換行（路由 `io.err`）
- `sprintf(s str) (out str)` — 返回格式化字串

#### Scenario: 純字串輸出
- **WHEN** 執行 `print('start')`
- **THEN** 輸出 `start\n`（無格式處理）

#### Scenario: 動態字串輸出
- **WHEN** 執行 `s = 'hello'; print(s)`
- **THEN** 輸出 `hello\n`（無格式處理）

### Requirement: io.out/io.err/io.outln/io.errln 跨平台
`io.out`/`io.err`/`io.outln`/`io.errln` SHALL 透過 `write` 內建函數輸出，底層 `write` 在 Windows 使用 `_write`、在 Unix 使用 `write`（已由 `decl.go:521-526` 平台分支處理）。需補充跨平台測試確保 Windows/macOS/Linux/arm64 行為一致。

## REMOVED Requirements

### Requirement: C 風格格式說明符支持
**Reason**: 改用具名格式化字串語法，C 風格 `%s`/`%lld`/`%g`/`%c`/`%d`/`%.*s`/`%08llx` 等說明符不再支持
**Migration**: 所有 `printf('%s', x)` 改為 `printf('{x}')`；`printf('%.9f\n', v)` 改為 `printf('{v:.9f}\n')`；`print(a, b, c)` 改為 `print('{a} {b} {c}')`

### Requirement: 列印家族變長位置參數
**Reason**: 改為單一格式字串參數，使用具名變量引用
**Migration**: `print(a, b, c)` 改為 `print('{a} {b} {c}')`；`print(value)` 改為 `print('{value}')` 或 `print(value.to-str())`

### Requirement: libc @printf/@sprintf/@fprintf 宣告
**Reason**: 列印家族改為路由至 io 模組（基於 `write` 系統呼叫），不再依賴 libc
**Migration**: 從 `decl.go` 移除 `@printf`/`@sprintf`/`@fprintf` 宣告、`@__stderrp`/`@stderr` 全域載入、`loadStderr` 函數

### Requirement: 類型特化列印變體
**Reason**: 格式化邏輯移至 `src/std/fmt.no` 的純 Nolang 輔助函數，程式碼生成改為字串拼接
**Migration**: 從 `call_stdlib.go` 移除 `print-i64`/`println-i64`/`print-byte`/`print-char`/`print-hex32`/`print-hex64`/`print-hex8`/`print-f64`/`println-f64`/`print-bool`/`println-bool`/`println-empty`/`print-variadic` 等變體及其 LLVM 生成邏輯
