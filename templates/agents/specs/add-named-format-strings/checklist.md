# Checklist

## 格式說明符解析器
- [ ] src/parser/format_spec.go 定義 FormatField/FormatSegment/FormatSpec 結構體
- [ ] ParseFormatString 正確解析 `{name:spec}`、`{{`/`}}` 轉義、未配對大括號錯誤
- [ ] ParseFormatSpec 正確解析 `[[fill]align][sign][#][0][width][grouping][.precision][type]`
- [ ] Go 單元測試覆蓋 `06`、`.2f`、`>10`、`#x`、`+`、`.2e`、`b`、`o`、`c`、`%`、轉義、錯誤案例

## f64 轉字串純 Nolang 實現
- [ ] src/std/str.no 實現 f64-to-str-fixed(v, precision)
- [ ] src/std/str.no 實現 f64-to-str-sci(v, precision)
- [ ] src/std/str.no 實現 f64-to-str-general(v, precision)
- [ ] 正確處理 NaN → "nan"、Inf → "inf"、-Inf → "-inf"、負零 → "-0..."
- [ ] Nolang 測試驗證固定點/科學記號/通用格式各場景

## 格式化輔助函數（src/std/fmt.no）
- [ ] fmt-int 支援 d/b/o/x/X/c 類型、寬度、0 填充、對齊、符號、# 替代形式
- [ ] fmt-uint 支援無號整數各類型
- [ ] fmt-f64 支援 e/E/f/F/g/G/% 類型、精度、寬度、對齊、符號
- [ ] fmt-str 支援寬度、對齊、填充、精度截斷
- [ ] fmt-bool 支援 true/false + 寬度對齊
- [ ] fmt-apply-spec 共用寬度/對齊/填充邏輯
- [ ] Nolang 測試覆蓋各類型與 spec 組合

## 內建註冊修改
- [ ] print/printf/eprint/eprintf 簽名改為單一 str 參數
- [ ] sprintf 簽名改為 (s str) (out str)
- [ ] Doc 字串更新說明新語法

## 編譯期驗證
- [ ] ValidatePrintFormat 實現於 src/build/transpiler.go
- [ ] 驗證字串字面量首參含 `{name:spec}` 時觸發格式驗證
- [ ] 驗證變量 name 在作用域可見
- [ ] 驗證 spec 語法正確
- [ ] 驗證類型/說明符相容（d/b/o/x/X/c→整數；e/E/f/F/g/G/%→浮點；s→字串）
- [ ] 驗證大括號配對
- [ ] 錯誤以 ValidateResult 回報，含 File/Line/Column，Source 為 "nolang-format-checker"
- [ ] VetFile 流水線註冊 ValidatePrintFormat
- [ ] no vet 與 no run 一致執行驗證

## 程式碼生成
- [ ] callFmt 對含 `{name:spec}` 的字串字面量生成字串拼接程式碼
- [ ] 拼接段呼叫 fmt-int/fmt-f64/fmt-str/fmt-bool 輔助函數
- [ ] print → io.outln；printf → io.out；eprint → io.errln；eprintf → io.err
- [ ] sprintf 生成拼接後返回結果
- [ ] 無 `{}` 的字串直接傳遞給 io.out/io.err
- [ ] 非字面量首參直接傳遞給 io.out/io.err（無格式處理）
- [ ] 移除所有類型特化變體（print-i64/println-i64/print-f64/print-byte/print-char/print-hex*/print-bool/println-bool/println-empty/print-variadic）
- [ ] 移除舊的 C 風格 % 參數數量 panic 檢查（call_stdlib.go:165-184）

## libc 移除
- [ ] decl.go 移除 @printf 宣告
- [ ] decl.go 移除 @sprintf 宣告
- [ ] decl.go 移除 @fprintf 宣告
- [ ] decl.go 移除 @__stderrp/@stderr external global 與 loadStderr 函數
- [ ] decl.go 移除 @.str.true/@.str.false 全域常量
- [ ] 保留 @.str.empty/@.str.r/@.str.oob 等仍需常量
- [ ] types.go 的 clibFuncNames 移除 printf/sprintf/fprintf

## io 跨平台
- [ ] io.no 的 write 調用正確使用 STDOUT-FD/STDERR-FD
- [ ] decl.go 的 _write（Windows）/write（Unix）平台分支有效
- [ ] 跨平台測試驗證 stdout/stderr 輸出

## 程式碼遷移
- [ ] src/std 所有 print/printf/eprint/eprintf/sprintf 遷移至新語法
- [ ] tests/ 所有調用點遷移至新語法
- [ ] bench/ 與外部 benchmarks 遷移至新語法
- [ ] tests/test-print-format.no 系統化測試覆蓋 spec 所有 Scenario
- [ ] tests/run-test.sh 所有測試通過
- [ ] benchmarks 輸出與 C 版本一致

## 文件與 skills
- [ ] docs/docs/std/overview.md fmt 章節更新
- [ ] docs/docs/std/overview.md io 章節補充跨平台說明
- [ ] docs/docs/lang/str.md 新增格式化字串語法說明
- [ ] docs/docs/lang/syntax.md 新增格式化字串段
- [ ] docs/i18n/en/ 英文鏡像同步更新
- [ ] .agents/skills/nolang-syntax/SKILL.md print/printf 章節更新
- [ ] .agents/skills/nolang-syntax/SKILL.md 新增格式說明符參考表

## 端到端驗證
- [ ] make no 成功生成 no 二進制
- [ ] make lsp 成功生成 LSP
- [ ] no vet 標準庫與測試無錯誤
- [ ] make package 構建交付物成功
- [ ] spec 中所有 Scenario 輸出符合預期
