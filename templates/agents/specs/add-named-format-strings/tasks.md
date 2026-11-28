# Tasks

- [ ] Task 1: 實現格式說明符解析器（src/parser/format_spec.go 新增）
  - [ ] SubTask 1.1: 定義 `FormatField` 結構體（Name、Spec、原始位置）與 `FormatSegment`（Literal 或 Field）
  - [ ] SubTask 1.2: 實現 `ParseFormatString(s string) ([]FormatSegment, error)` — 解析 `{name[:spec]}`、`{{`/`}}` 轉義、未配對大括號錯誤
  - [ ] SubTask 1.3: 實現 `ParseFormatSpec(spec string) (*FormatSpec, error)` — 解析 `[[fill]align][sign][#][0][width][grouping][.precision][type]`
  - [ ] SubTask 1.4: 撰寫 Go 單元測試覆蓋各類 spec（`06`、`.2f`、`>10`、`#x`、`+`、`.2e`、`b`、`o`、`c`、`%`、`{{}}` 轉義、錯誤案例）

- [ ] Task 2: 在 src/std/str.no 實現 f64 轉字串純 Nolang 函數
  - [ ] SubTask 2.1: 實現 `f64-to-str-fixed(v f64, precision i64) str` — 固定點格式化，處理符號、四捨五入、補零
  - [ ] SubTask 2.2: 實現 `f64-to-str-sci(v f64, precision i64) str` — 科學記號格式化（如 `1.23e+04`）
  - [ ] SubTask 2.3: 實現 `f64-to-str-general(v f64, precision i64) str` — 通用格式（g），根據指數自動選擇固定點或科學記號
  - [ ] SubTask 2.4: 處理特殊值：NaN → `"nan"`、+Inf → `"inf"`、-Inf → `"-inf"`、負零 → `"-0..."`
  - [ ] SubTask 2.5: 撰寫 Nolang 測試驗證 `f64-to-str-fixed`/`sci`/`general` 各場景

- [ ] Task 3: 在 src/std/fmt.no 實現格式化輔助函數（純 Nolang）
  - [ ] SubTask 3.1: 實現 `fmt-int(v i64, spec str) str` — 支援 d/b/o/x/X/c 類型、寬度、0 填充、對齊、符號、# 替代形式
  - [ ] SubTask 3.2: 實現 `fmt-uint(v u64, spec str) str` — 無號整數版本
  - [ ] SubTask 3.3: 實現 `fmt-f64(v f64, spec str) str` — 支援 e/E/f/F/g/G/% 類型、精度、寬度、對齊、符號
  - [ ] SubTask 3.4: 實現 `fmt-str(s str, spec str) str` — 支援寬度、對齊、填充、精度截斷
  - [ ] SubTask 3.5: 實現 `fmt-bool(b bool, spec str) str` — `true`/`false` + 寬度對齊
  - [ ] SubTask 3.6: 實現 `fmt-apply-spec(s str, spec str, is-num bool) str` — 共用的寬度/對齊/填充應用邏輯
  - [ ] SubTask 3.7: 撰寫 Nolang 測試覆蓋各類型與 spec 組合

- [ ] Task 4: 修改 src/builtin/fmt.go 內建註冊
  - [ ] SubTask 4.1: `print`/`printf`/`eprint`/`eprintf` 簽名改為單一 `str` 參數，移除 variadic 標記
  - [ ] SubTask 4.2: `sprintf` 簽名改為 `(s str) (out str)`
  - [ ] SubTask 4.3: 更新 Doc 字串說明新格式化字串語法

- [ ] Task 5: 新增編譯期驗證 ValidatePrintFormat（src/build/transpiler.go）
  - [ ] SubTask 5.1: 實現 `ValidatePrintFormat(program, scope) []ValidateResult` — 遍歷 print/printf/eprint/eprintf/sprintf 調用
  - [ ] SubTask 5.2: 對字串字面量首參呼叫 `ParseFormatString`，解析替換欄位
  - [ ] SubTask 5.3: 驗證 `name` 在當前作用域可見（復用 `ValidateUndefinedVars` 的作用域邏輯）
  - [ ] SubTask 5.4: 驗證變量類型與 spec 類型相容（d/b/o/x/X/c→整數；e/E/f/F/g/G/%→浮點；s→字串）
  - [ ] SubTask 5.5: 回報帶 File/Line/Column 的 `ValidateResult`，Source 為 `"nolang-format-checker"`
  - [ ] SubTask 5.6: 在 src/lsp/vet.go 的 `VetFile` 流水線註冊 `ValidatePrintFormat`

- [ ] Task 6: 重寫 callFmt 程式碼生成（src/build/llvm/call_stdlib.go）
  - [ ] SubTask 6.1: 對含 `{name:spec}` 的字串字面量，生成字串拼接程式碼（literal 段 + fmt-int/fmt-f64/fmt-str/fmt-bool 調用）
  - [ ] SubTask 6.2: `print` 生成 `io.outln(result)` 調用；`printf` 生成 `io.out(result)`；`eprint` → `io.errln`；`eprintf` → `io.err`
  - [ ] SubTask 6.3: `sprintf` 生成字串拼接後返回結果
  - [ ] SubTask 6.4: 無 `{}` 的字串字面量或非字面量首參，直接傳遞給 io.out/io.err（無格式處理）
  - [ ] SubTask 6.5: 移除所有類型特化變體（print-i64/println-i64/print-f64/print-byte/print-char/print-hex*/print-bool/println-bool/println-empty/print-variadic）及其生成邏輯
  - [ ] SubTask 6.6: 移除舊的 C 風格 `%` 參數數量 panic 檢查（call_stdlib.go:165-184）

- [ ] Task 7: 移除 libc 列印依賴（src/build/llvm/decl.go）
  - [ ] SubTask 7.1: 移除 `declare i32 @printf(i8*, ...)` 宣告
  - [ ] SubTask 7.2: 移除 `declare i32 @sprintf(i8*, i8*, ...)` 宣告
  - [ ] SubTask 7.3: 移除 `declare i32 @fprintf(i8*, i8*, ...)` 宣告
  - [ ] SubTask 7.4: 移除 `@__stderrp`/`@stderr` external global 宣告與 `loadStderr` 函數
  - [ ] SubTask 7.5: 移除 `@.str.true`/`@.str.false` 全域常量（改由 fmt.no 的 `fmt-bool` 處理）
  - [ ] SubTask 7.6: 確認 `@.str.empty`/`@.str.r`/`@.str.oob` 等仍需保留的常量未被誤刪
  - [ ] SubTask 7.7: 更新 src/build/llvm/types.go 的 `clibFuncNames` 移除 printf/sprintf/fprintf

- [ ] Task 8: 確認 io.out/io.err/io.outln/io.errln 跨平台正確性
  - [ ] SubTask 8.1: 檢查 src/std/io.no 的 `write` 調用是否正確使用 STDOUT-FD/STDERR-FD
  - [ ] SubTask 8.2: 確認 decl.go:521-526 的 `_write`（Windows）/`write`（Unix）平台分支仍有效
  - [ ] SubTask 8.3: 撰寫跨平台測試（tests/test-io-cross-platform.no）驗證 stdout/stderr 輸出

- [ ] Task 9: 遷移 src/std 至新格式化字串語法
  - [ ] SubTask 9.1: 搜索 src/std/ 下所有 print/printf/eprint/eprintf/sprintf 調用點
  - [ ] SubTask 9.2: 將 `printf('%s', x)` 改為 `printf('{x}')`；`print(a, b)` 改為 `print('{a} {b}')`
  - [ ] SubTask 9.3: 將 `printf('%lld', x)` 改為 `printf('{x}')`；`printf('%g', x)` 改為 `printf('{x}')`
  - [ ] SubTask 9.4: 將 `printf('%.9f\n', v)` 改為 `printf('{v:.9f}\n')`
  - [ ] SubTask 9.5: 執行 `no vet` 驗證 src/std 無錯誤

- [ ] Task 10: 遷移 tests/ 至新格式化字串語法
  - [ ] SubTask 10.1: 搜索 tests/ 下所有 print/printf/eprint/eprintf/sprintf 調用點
  - [ ] SubTask 10.2: 逐一遷移至新語法
  - [ ] SubTask 10.3: 新增 tests/test-print-format.no 系統化測試格式化字串（覆蓋 spec 中所有 Scenario）
  - [ ] SubTask 10.4: 執行 tests/run-test.sh 驗證所有測試通過

- [ ] Task 11: 遷移 bench/ 與外部 benchmarks 至新語法
  - [ ] SubTask 11.1: 遷移 /Users/lizongying/IdeaProjects/no/bench/ 下所有 print/printf
  - [ ] SubTask 11.2: 遷移 /Users/lizongying/IdeaProjects/benchmarks-no/benchmarks/ 下 12 項基準的 nolang/main.no
  - [ ] SubTask 11.3: 驗證遷移後輸出與 C 版本一致（使用 tests/compare/compare.go）

- [ ] Task 12: 更新文件
  - [ ] SubTask 12.1: 更新 docs/docs/std/overview.md 的 fmt 章節，說明新格式化字串語法與 io 路由
  - [ ] SubTask 12.2: 更新 docs/docs/std/overview.md 的 io 章節，補充跨平台說明
  - [ ] SubTask 12.3: 更新 docs/docs/lang/str.md，新增格式化字串語法說明與範例
  - [ ] SubTask 12.4: 更新 docs/docs/lang/syntax.md，新增格式化字串語法段
  - [ ] SubTask 12.5: 同步更新 docs/i18n/en/ 英文鏡像對應章節

- [ ] Task 13: 更新 skills
  - [ ] SubTask 13.1: 更新 .agents/skills/nolang-syntax/SKILL.md 的 print/printf 章節，說明新語法
  - [ ] SubTask 13.2: 新增格式說明符語法參考表
  - [ ] SubTask 13.3: 執行 `no vet` 驗證標準庫無新錯誤

- [ ] Task 14: 端到端驗證
  - [ ] SubTask 14.1: 執行 `make no` 生成 no 二進制
  - [ ] SubTask 14.2: 執行 `make lsp` 生成 LSP
  - [ ] SubTask 14.3: 執行 `no vet` 驗證標準庫與測試無錯誤
  - [ ] SubTask 14.4: 執行 `make package` 構建交付物
  - [ ] SubTask 14.5: 驗證 spec 中所有 Scenario 的輸出符合預期

# Task Dependencies
- [Task 2] 依賴 [Task 1]（f64 轉字串需理解 spec 解析，雖可獨立實現但測試需 spec）
- [Task 3] 依賴 [Task 1]（fmt-* 需 ParseFormatSpec）與 [Task 2]（fmt-f64 需 f64-to-str-*）
- [Task 5] 依賴 [Task 1]（ValidatePrintFormat 需 ParseFormatString/ParseFormatSpec）
- [Task 6] 依賴 [Task 1]、[Task 3]（程式碼生成需呼叫 fmt-* 輔助函數）、[Task 4]（簽名已更新）
- [Task 7] 依賴 [Task 6]（確認無程式碼再引用 libc 列印函數後才移除宣告）
- [Task 9] 依賴 [Task 6]（新程式碼生成已就緒）
- [Task 10] 依賴 [Task 6]、[Task 9]
- [Task 11] 依賴 [Task 6]、[Task 9]
- [Task 12]、[Task 13] 可與 [Task 9]-[Task 11] 平行
- [Task 14] 依賴所有前置任務
