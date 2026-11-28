# Checklist

## Phase 1: 數學函數
- [x] cbrt 在 math.no 中有 Nolang 實現（處理正數、負數、零）
- [x] cbrt 的 CLibCall 已從 math_f64.go 移除
- [x] `declare double @cbrt(double)` 已從 decl.go 移除
- [x] "cbrt" 已從 types.go clibFuncNames 移除
- [x] hypot 在 math.no 中有 Nolang 實現
- [x] hypot 的 CLibCall 已從 math_f64.go 移除
- [x] `declare double @hypot(double, double)` 已從 decl.go 移除
- [x] "hypot" 已從 types.go clibFuncNames 移除
- [x] fmod 在 math.no 中有 Nolang 實現（處理 y==0）
- [x] fmod 的 CLibCall 已從 math_f64.go 移除
- [x] `declare double @fmod(double, double)` 已從 decl.go 移除
- [x] "fmod" 已從 types.go clibFuncNames 移除

## Phase 2: 整數轉字串
- [x] i64-to-str 在 number.no 中有 Nolang 實現（處理 0、負數、正數，避免 i64.MIN 溢出）
- [x] u64-to-str 在 number.no 中有 Nolang 實現（處理 0、正數）
- [x] int.to-str 聯合類型方法覆蓋 i8/i16/i32/i64/u8/u16/u32/u64（transpiler 單態化為 `int.to-str__<type>`）
- [x] i8/i16/i32.to-str 委託 i64-to-str（實際由 int.to-str 聯合方法取代，舊代碼保留為向後兼容）
- [x] u8/u16/u32.to-str 委託 u64-to-str（同上）
- [x] byte.to-str 和 char-to-str 有 Nolang 實現（char-to-str 使用 UTF-8 編碼，取代 sprintf %c）
- [x] 所有整數 to-str 的 sprintf CLibCall 已從 strconv.go 移除
- [x] stmt.go strFns map 中已添加 `"int.to-str": true` 以正確推導返回型別
- [x] transpiler.go rewriteUnionCalls 已修復 IfExpression 漏走 LetStatement 的 bug（提取 rewriteUnionCallStmts）
- [x] i64.MIN 邊界 bug 已修復（(-9223372036854775807 - 1).to-str() == "-9223372036854775808"）
- [x] call.go 中的臨時調試輸出（NOLANG_CALL_DEBUG）已移除

## Phase 3: 字串轉整數
- [x] str.to-i64 不再使用 atoi CLibCall（使用 str.no 中的 Nolang 實現）
- [x] str.to-u64 不再使用 strtoull CLibCall（使用 str.no 中的 Nolang 實現）
- [x] `declare i32 @atoi(i8*)` 已從 decl.go 移除
- [x] `declare i64 @strtoull(i8*, i8**, i32)` 已從 decl.go 移除
- [x] "atoi" 已從 types.go clibFuncNames 移除
- [x] "strtoull" 已從 types.go clibFuncNames 移除
- [x] builtin_test.go 中 TestStrconvCLibCallMethods 已移除 atoi/strtoull 用例
- [x] call.go 註釋已更新移除 @atoi / @strtoull 提及
- [x] `go test ./builtin/... -v` 全部通過（TestStrconvCLibCallMethods PASS）

## Phase 4: 驗證
- [x] `make no` 編譯通過
- [x] `no vet ./src/std` 無錯誤
- [x] `go test ./builtin/... -v` 全部通過
- [x] cbrt(27.0) == 3
- [x] cbrt(-8.0) == -2
- [x] cbrt(0.0) == 0
- [x] hypot(3.0, 4.0) == 5.0
- [x] fmod(10.5, 3.0) == 1.5
- [x] fmod(10.0, 3.0) == 1
- [x] (42).to-str() == "42"
- [x] (-42).to-str() == "-42"
- [x] (0).to-str() == "0"
- [x] (999).to-str() == "999"
- [x] (12345).to-str() == "12345"
- [x] (9223372036854775807).to-str() == "9223372036854775807" (i64.MAX)
- [x] (-9223372036854775807 - 1).to-str() == "-9223372036854775808" (i64.MIN)
- [x] (12345).to-str().to-i64() == 12345 (往返轉換)
- [ ] "42".to-i64() == val(42)   （Phase 3 已完成，待測試）
- [ ] "-42".to-i64() == val(-42) （Phase 3 已完成，待測試）
- [ ] "42".to-u64() == val(42)   （Phase 3 已完成，待測試）

## Phase 1 附帶修復（前置 bug）
- [x] decl.go 已添加 `declare i8* @memset(i8*, i32, i64)` 修復 nolang.inflate_raw 調用
- [x] expr.go 中 7 處 @llvm.memcpy 調用已添加第 4 個參數 `i1 false`
- [x] call_stdlib.go 中 5 處 @llvm.memcpy 調用已添加第 4 個參數 `i1 false`
- [x] call.go 註釋已更新移除 @fmod / @hypot / @cbrt 提及

## Phase C: 浮點轉字串與 str 轉浮點
- [x] f64-to-str 在 number.no 中有 Nolang 實現（處理 NaN/±0/±inf、6 位有效數字、科學記號）
- [x] f64.to-str 方法呼叫 f64-to-str
- [x] f64-to-str 中特殊值字串字面量使用 `.copy()` 建立堆副本，避免 emitHeapFree abort
- [x] bool-to-str 在 call.go genForwardFunc 中重寫：select + malloc + memcpy + insertvalue
- [x] bool-to-str 在 call_stdlib.go callStrconv 中同步重寫（雖為 dead code，保持一致）
- [x] bool-to-str 不再使用 @strlen
- [x] bool-to-str 返回堆分配資料，避免釋放 @.str.true / @.str.false 全局常量
- [x] str.to-byte 修復返回 0 的問題，改為直接解析（與 str.to-u8 一致）
- [x] str.to-f32 修正 option-match `f: { ... }` 語法，委託 str.to-f64 + f64-to-f32
- [x] tests/strconv.no 中 17 個測試函數全部通過

## Phase C 附帶修復（heapVars / emitHeapFree 安全性）
- [x] f64-to-str 中 `'nan'`/`'0'`/`'-inf'`/`'inf'` 字串字面量賦值改用 `.copy()`
- [x] bool-to-str 使用 malloc + memcpy 建立堆副本（取代全局常量指標）
- [x] str.to-byte 改為直接解析（避免 ?i64 賦值給 ?byte 的型別錯誤）

## Phase D: f32.to-str 取代 sprintf %g CLibCall
- [x] f32-to-f64 內建函數已新增（LLVMConvF32ToF64, fpext）
- [x] generator.go genLLVMConv 新增 LLVMConvF32ToF64 case
- [x] builtin_test.go TestLLVMConvMethods 含 f32-to-f64 案例
- [x] number.no 中 f32.to-str 方法透過 f32-to-f64 + f64-to-str 實現
- [x] strconv.go 中 f32.to-str 的 CLibCall（SprintfFmt "%g"）已移除
- [x] decl.go 中 @.strconv_buf 全局變數已移除（不再需要）
- [x] builtin_test.go TestStrconvSprintfMethods 驗證無 sprintf CLibCall 殘留
- [x] genTypedArg Identifier case 有 isLocalVar 檢查（funcLocalNames 優先於 funcRetTypes）
- [x] generateCallArg Identifier case 有 isLocalVar 檢查（同步修復）
- [x] tests/strconv.no 中 test-f32-to-str 測試通過（3.14, 0）
- [x] decl.go 新增 sincos 實現（解決 macOS arm64 _sincos 連結錯誤）
- [x] sincos 標記 optnone noinline 防止 llc 遞迴合併 sin+cos

## Phase E: 移除無用 declare 與替換 @strlen 為內部實現
- [x] `declare i8* @localtime(i8*)` 已從 decl.go 移除（從未引用）
- [x] `declare i64 @strftime(i8*, i64, i8*, i8*)` 已從 decl.go 移除（從未引用）
- [x] `declare i8* @realloc(i8*, i64)` 已從 decl.go 移除（從未引用）
- [x] decl.go 新增 `define internal i64 @nolang.strlen(i8*)` 內部函數（循環到 null 結束符）
- [x] `declare i64 @strlen(i8*)` 已從 decl.go 移除
- [x] "strlen" 已從 types.go clibFuncNames 移除
- [x] call.go 中 2 處 @strlen 已替換為 @nolang.strlen
- [x] generator.go 中 2 處 @strlen 已替換為 @nolang.strlen
- [x] call_stdlib.go 中 3 處 @strlen 已替換為 @nolang.strlen
- [x] `make no` 編譯通過
- [x] `./bin/no vet ./src/std` 無錯誤
- [x] `go test ./builtin/... ./parser/... ./build/...` 全部通過
- [x] tests/strconv.no 全部通過
- [x] `get-env("HOME")` 功能驗證通過（正確印出 `/Users/lizongying`）

### Pre-existing bug（與 Phase E 無關，已修復）
- [x] `str == nil` 比較生成非法 IR `%str-long* 0`（main 分支即可重現）
  - 修復：expr.go generateInfixI1/generateInfix 新增 %str-long == nil 處理（比較 data 指標 field 2 == 0）
  - 新增 isNilLiteral 輔助函數，字串比較分派處 guard
- [x] `get-env` 返回值在 emitHeapFree 釋放時 abort（main 分支即可重現，libc 靜態記憶體不應被 free）
  - 修復：generator.go RetCStrToStr 路徑重寫——malloc + memcpy 複製 C 字串到堆緩衝區
  - NULL 檢查：getenv 返回 NULL 時產生 nil %str-long（data=0），使 `v == nil` 成立
  - PHI 節點合併 nil 與 non-nil 路徑
- [x] RetCStrToStr 標籤碰撞（同函數多次呼叫 get-env 時 cstr.nil/cstr.copy/cstr.merge 衝突）
  - 修復：標籤附加唯一 tmpIdx 後綴

## Phase F: 替換 @strerror 為 Nolang 實現
- [x] os.no 中 strerror 函數以 Nolang 查表實現（POSIX errno 1-40 + 網路 errno 98-113）
- [x] 未知 errno 返回 `"Unknown error: " + errnum.to-str()`
- [x] os.go 中 strerror 的 CLibCall BuiltinMethod 已移除
- [x] `declare i8* @strerror(i32)` 已從 decl.go 移除
- [x] os.no 中舊的 `; build-in (CLibCall: strerror)` 註釋塊已移除（避免重複定義）
- [x] `make no` 編譯通過
- [x] `./bin/no vet ./src/std` 無錯誤
- [x] `go test ./build/... ./builtin/... ./lexer/... ./parser/... ./lsp/...` 全部通過
- [x] strerror 功能測試通過（errno 2/13/22/98/111/999）
- [x] err.err-from-errno(2).msg == "No such file or directory"
- [x] Bug 1+2 驗證通過（str == nil / get-env(NULL) / 多次 get-env）

## Phase G: 替換 @strtod / @strtoll 為內部 LLVM 實現
- [x] decl.go 新增 `define internal i64 @nolang.strtoll(i8*)` —— base-10 整數解析器
  - 跳過前導空白、處理可選符號、逐位累積
- [x] decl.go 新增 `define internal double @nolang.strtod(i8*)` —— 浮點數解析器
  - 整數部分 + 小數部分 + 指數部分（使用 @llvm.pow.f64）
- [x] call.go ffi-cstr-at-int 改用 `@nolang.strtoll`（原先呼叫未宣告的 @strtoll）
- [x] call.go ffi-cstr-at-float 改用 `@nolang.strtod`
- [x] `declare double @strtod(i8*, i8**)` 已從 decl.go 移除
- [x] `make no` 編譯通過
- [x] `./bin/no vet ./src/std` 無錯誤
- [x] `go test ./build/... ./builtin/... ./lexer/... ./parser/... ./lsp/...` 全部通過
- [x] `make package` 成功，產出 `bin/vscode-nolang-0.1.81.vsix`（3.73MB, 330 files）
