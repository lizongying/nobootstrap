# Tasks

## Phase 1: 數學函數（最簡單，純計算）

- [x] Task 1: 在 math.no 中實現 cbrt 函數
  - [x] 使用 `exp(log(|x|) / 3.0)` 計算立方根（避免與 number.no / bigint.no 中整數 pow 的名稱衝突）
  - [x] 處理負數：`x < 0` 時返回 `-exp(log(-x) / 3.0)`
  - [x] 處理零：直接返回 0
  - [x] 從 math_f64.go 移除 cbrt 的 CLibCall builtin
  - [x] 從 decl.go 移除 `declare double @cbrt(double)`
  - [x] 從 types.go clibFuncNames 移除 "cbrt"

- [x] Task 2: 在 math.no 中實現 hypot 函數
  - [x] 使用 `sqrt(x*x + y*y)` 實現
  - [x] 從 math_f64.go 移除 hypot 的 CLibCall builtin
  - [x] 從 decl.go 移除 `declare double @hypot(double, double)`
  - [x] 從 types.go clibFuncNames 移除 "hypot"

- [x] Task 3: 在 math.no 中實現 fmod 函數
  - [x] 使用 `x - trunc(x/y) * y` 實現
  - [x] 處理 y == 0 的特殊情況（返回 NaN）
  - [x] 從 math_f64.go 移除 fmod 的 CLibCall builtin
  - [x] 從 decl.go 移除 `declare double @fmod(double, double)`
  - [x] 從 types.go clibFuncNames 移除 "fmod"

## Phase 2: 整數轉字串（中等難度）

- [x] Task 4: 在 number.no 中實現 i64-to-str 函數
  - [x] 處理 0 的特殊情況
  - [x] 處理負數：不取絕對值，直接對負數做 srem/sdiv 並映射餘數到 [0, 9]（避免 i64.MIN 溢出）
  - [x] 逐位提取數字（n % 10），逆序存入緩衝區
  - [x] 添加負號前綴
  - [x] 返回 str 類型

- [x] Task 5: 在 number.no 中實現 u64-to-str 函數
  - [x] 處理 0 的特殊情況
  - [x] 逐位提取數字（n % 10），逆序存入緩衝區
  - [x] 返回 str 類型

- [x] Task 6: 移除整數 to-str 的 sprintf builtin
  - [x] 從 strconv.go 移除 i8/i16/i32/i64.to-str 的 CLibCall
  - [x] 從 strconv.go 移除 u8/u16/u32/u64.to-str 的 CLibCall
  - [x] 從 strconv.go 移除 byte.to-str 和 char-to-str 的 CLibCall
  - [x] 確保 Nolang 實現能正確覆蓋所有整數類型（透過聯合類型方法 `int.to-str`）

- [x] Task 6a: 實現聯合類型方法 `int.to-str` 處理所有整數型別
  - [x] 在 number.no 中定義 `int.to-str` 聯合方法（涵蓋 i8/i16/i32/i64/u8/u16/u32/u64）
  - [x] 在 stmt.go 的 strFns map 中添加 `"int.to-str": true`
  - [x] 修復 i64.MIN 邊界溢出 bug（使用負數 srem 取餘，避免 `0 - n` 在 n = i64.MIN 時溢出）
  - [x] 修復 transpiler.go 中 rewriteUnionCalls IfExpression 只走 ExpressionStatement 的 bug（提取 rewriteUnionCallStmts 獨立函數）

- [x] Task 6b: 移除 call.go 中的臨時調試輸出（NOLANG_CALL_DEBUG）

## Phase 3: 移除字串轉整數的 libc 依賴

- [x] Task 7: 移除 str.to-i64 的 atoi builtin
  - [x] 確認 str.no 中的 str.to-i64 實現完整可用
  - [x] 從 strconv.go 移除 str.to-i64 的 CLibCall
  - [x] 從 decl.go 移除 `declare i32 @atoi(i8*)`
  - [x] 從 types.go clibFuncNames 移除 "atoi"

- [x] Task 8: 移除 str.to-u64 的 strtoull builtin
  - [x] 確認 str.no 中的 str.to-u64 實現完整可用
  - [x] 從 strconv.go 移除 str.to-u64 的 CLibCall
  - [x] 從 decl.go 移除 `declare i64 @strtoull(i8*, i8**, i32)`
  - [x] 從 types.go clibFuncNames 移除 "strtoull"

- [x] Task 8a: 更新 builtin_test.go 移除 atoi/strtoull 測試用例
- [x] Task 8b: 更新 call.go 註釋移除 @atoi / @strtoull 提及
- [x] Task 8c: 執行 `go test ./builtin/... -v` 驗證測試通過

## Phase 4: 驗證

- [x] Task 9: 執行 `make no` 確認編譯通過
- [x] Task 10: 執行 `no vet ./src/std` 確認標準庫無錯誤
- [x] Task 11: 執行 builtin 測試 `go test ./builtin/... -v`
- [x] Task 12: 編寫並執行 Nolang 測試驗證 cbrt/hypot/fmod 正確性
- [x] Task 13: 編寫並執行 Nolang 測試驗證整數轉字串正確性
  - [x] 正數：(42).to-str() == "42", (999).to-str() == "999", (12345).to-str() == "12345"
  - [x] 零：(0).to-str() == "0"
  - [x] 負數：(-100).to-str() == "-100"
  - [x] i64.MAX：9223372036854775807 正確
  - [x] i64.MIN：-9223372036854775808 正確（邊界 bug 已修復）
  - [x] 往返：(12345).to-str().to-i64() == 12345

## Phase C: 浮點轉字串與 str 轉浮點（Nolang 實現，取代 sprintf %g 與 strtod CLibCall）

- [x] Task C1: 在 number.no 中實現 f64-to-str 函數
  - [x] 處理特殊值：NaN、±0、±inf
  - [x] 使用 log10/exp 計算指數，6 位有效數字模擬 C %g 格式
  - [x] 去除尾隨零，e < -4 或 e >= 6 時使用科學記號
  - [x] 使用 `.copy()` 建立字串字面量的堆副本，避免 emitHeapFree 釋放全局常量資料導致 abort

- [x] Task C2a: 重寫 bool-to-str 內建函數（call.go genForwardFunc 與 call_stdlib.go callStrconv）
  - [x] 使用 `select i1` 取代 @strlen 取得字串長度（4 或 5）
  - [x] 使用 `@malloc(6)` + `@llvm.memcpy` 建立堆副本，避免 emitHeapFree 釋放 @.str.true/@.str.false 全局常量
  - [x] 透過 insertvalue 構造 %str-long SSA 值返回

- [x] Task C2b: 修復 str.to-byte 返回 0 的問題
  - [x] 重寫為直接解析（與 str.to-u8 相同模式），避免 option-match 委託導致型別錯誤
  - [x] 拒絕負號，接受正號，範圍檢查 0~255

- [x] Task C2c: 修復 str.to-f32 語法
  - [x] 修正 option-match `f: { ... }` 語法（VS Code LSP/formatter 可能誤刪冒號，但 `no vet` 接受）
  - [x] 委託 str.to-f64 後再 f64-to-f32 轉換

- [x] Task C3: 驗證
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./builtin/... ./parser/... ./build/...` 全部通過
  - [x] tests/strconv.no 中 17 個測試函數全部通過：
    str-to-i64/i32/i16/i8, str-to-u64, str-to-f64, str-to-bool,
    str-to-byte, i64-to-str, i32-to-str, u64-to-str, f64-to-str,
    bool-to-str, byte-to-str, roundtrip-i64, roundtrip-f64, edge-i64

## Phase 1 附帶修復（前置 bug）

- [x] Task A: 修復 decl.go 中 nolang.inflate_raw 調用未聲明的 @memset（添加 `declare i8* @memset(i8*, i32, i64)`）
- [x] Task B: 修復多個文件中 @llvm.memcpy.p0i8.p0i8.i64 調用缺少第 4 個參數 `i1 false` 的問題（LLVM 21 要求 4 參數）
  - [x] expr.go: 7 處
  - [x] call_stdlib.go: 5 處（含 2 處特殊格式）

## Phase C 附帶修復（heapVars / emitHeapFree 安全性）

- [x] Task C-Fix1: f64-to-str 中 `'nan'`/`'0'`/`'-inf'`/`'inf'` 字串字面量直接賦值給 out 參數導致 emitHeapFree abort
  - [x] 根因：字串字面量資料指向全局常量，emitHeapFree 嘗試 free 時觸發 "pointer being freed was not allocated"
  - [x] 修復：所有字串字面量賦值改用 `.copy()` 建立堆副本

- [x] Task C-Fix2: bool-to-str 使用 @strlen 並返回全局常量資料指標導致 emitHeapFree abort
  - [x] 根因：@.str.true / @.str.false 為全局常量，被 emitHeapFree 釋放時 abort
  - [x] 修復：使用 select 取得長度，malloc + memcpy 建立堆副本

- [x] Task C-Fix3: str.to-byte 使用 option-match 委託導致型別錯誤（?i64 賦值給 ?byte）
  - [x] 修復：改為直接解析模式（與 str.to-u8 一致）

## Phase D: f32.to-str 取代 sprintf %g CLibCall（最後一處 sprintf 依賴）

- [x] Task D1: 新增 f32-to-f64 內建函數（LLVM fpext 轉換）
  - [x] builtin.go 新增 LLVMConvF32ToF64 常數
  - [x] strconv.go 新增 f32-to-f64 BuiltinMethod（ReceiverGlobal, LLVMConv）
  - [x] generator.go genLLVMConv 新增 LLVMConvF32ToF64 case（生成 `fpext float ... to double`）
  - [x] builtin_test.go TestLLVMConvMethods 新增 f32-to-f64 測試案例

- [x] Task D2: 在 number.no 中實現 f32.to-str 方法
  - [x] 透過 f32-to-f64 拓寬後委託 f64-to-str，取代 sprintf %g CLibCall
  - [x] 移除 strconv.go 中 f32.to-str 的 CLibCall（SprintfFmt "%g"）
  - [x] 移除 decl.go 中 @.strconv_buf 全局變數（僅 f32.to-str CLibCall 使用）

- [x] Task D3: 修復方法接收者被誤認為全局函數指標的 bug
  - [x] 根因：test-f32-to-str 中局部變數 `f f32` 與 des.no 中全局函數 `f` 同名，genTypedArg 將 `f` 誤當作函數指標
  - [x] 修復：genTypedArg 在 Identifier case 新增 isLocalVar 檢查（funcLocalNames 優先於 funcRetTypes）
  - [x] 同步：generateCallArg 已有相同修復（前期已完成）
  - [x] 驗證：IR 中 `f.to-str()` 正確生成 `call void @f32.to-str(float* %f, ...)`，不再生成 `%fnptr.arg` 指標

- [x] Task D4: 修復 macOS arm64 _sincos 連結錯誤（前置 bug）
  - [x] 根因：math.no 中 `tan = (x) { sin(x) / cos(x) }`，llc DAG combiner 將同參數的 sin+cos 合併為 sincos 呼叫，macOS libm 不導出 sincos
  - [x] 修復：decl.go 新增 `define void @sincos(...)` 實現（呼叫 llvm.sin.f64 + llvm.cos.f64），標記 `optnone noinline` 防止 llc 遞迴合併
  - [x] 此為前置 bug（與 Phase D 無關），但 Phase D 測試時因快取失效而暴露

- [x] Task D5: 驗證
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./builtin/... ./parser/... ./build/...` 全部通過
  - [x] tests/strconv.no 中 18 個測試函數全部通過（含新增 test-f32-to-str）
  - [x] builtin_test.go TestStrconvSprintfMethods 驗證無 sprintf CLibCall 殘留

## Phase E: 移除無用 declare 與替換 @strlen 為內部實現

- [x] Task E1: 移除從未使用的 libc declare
  - [x] `declare i8* @localtime(i8*)`（從未被引用）
  - [x] `declare i64 @strftime(i8*, i64, i8*, i8*)`（從未被引用）
  - [x] `declare i8* @realloc(i8*, i64)`（從未被引用，Nolang 端使用 malloc + memcpy 手動擴容）

- [x] Task E2: 用內部 `@nolang.strlen` 取代 libc `@strlen`
  - [x] decl.go 新增 `define internal i64 @nolang.strlen(i8* %s)` 實現（簡單循環到 null 結束符）
  - [x] decl.go 移除 `declare i64 @strlen(i8*)`
  - [x] types.go clibFuncNames 移除 `"strlen"`
  - [x] call.go 兩處 `@strlen` 替換為 `@nolang.strlen`（makeNullTerminatedStr 與 RetCStrToStr 路徑）
  - [x] generator.go 兩處 `@strlen` 替換為 `@nolang.strlen`（RetBuf 與 RetCStrToStr 路徑）
  - [x] call_stdlib.go 三處 `@strlen` 替換為 `@nolang.strlen`（argv / fgets / readdir d_name）

- [x] Task E3: 驗證
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./builtin/... ./parser/... ./build/...` 全部通過（tmp/ 建置失敗為無關的 main 重複宣告）
  - [x] tests/strconv.no 全部通過
  - [x] `get-env("HOME")` 功能驗證：正確印出 `/Users/lizongying`（@nolang.strlen 用於 getenv 返回的 C 字串長度計算）

- [x] Task E4: 已隔離兩個 pre-existing bug（與 Phase E 無關，main 分支即可重現）
  - [x] `str == nil` 比較生成非法 IR `%str-long* 0`（GEP 的指標運算元必須是指標型別，不接受整數常量 0）
  - [x] `get-env` 返回值在函數結束時 emitHeapFree 嘗試釋放 libc 靜態記憶體導致 abort（應改為不追蹤 libc 返回的 C 字串）

## Phase E-Fix: 修復兩個 pre-existing bug

- [x] Task EF1: 修復 `str == nil` 比較生成非法 IR
  - [x] 根因：`generateInfixI1` / `generateInfix` 只處理 `%option` 型別的 nil 比較；`%str-long` 變數落入 `generateStringCmpI1`，將 nil 視為 `%str-long* 0`（整數 0 作為 GEP 指標運算元）
  - [x] 修復：在 `generateInfixI1`（i1 路徑）和 `generateInfix`（i64 路徑）新增 `%str-long == nil` 處理——比較 data 指標（field 2）是否為 0
  - [x] 新增 `isNilLiteral` 輔助函數，在字串比較分派處加入 guard 避免 str == nil 落入 strcmp 路徑

- [x] Task EF2: 修復 `get-env` 返回值在 emitHeapFree 時 abort
  - [x] 根因：RetCStrToStr 路徑將 libc 靜態記憶體指標（getenv 返回值）直接存為 %str-long data，emitHeapFree 嘗試 free 時 abort
  - [x] 修復：重寫 RetCStrToStr 路徑——malloc + memcpy 複製 C 字串資料到堆緩衝區，emitHeapFree 可安全釋放
  - [x] 新增 NULL 檢查：getenv 返回 NULL 時產生 nil %str-long（data=0），使 `v == nil` 成立
  - [x] PHI 節點合併 nil（data=null, len=0）與 non-nil（data=malloc'd, len=strlen）路徑

- [x] Task EF3: 修復 RetCStrToStr 標籤碰撞（同函數多次呼叫 get-env）
  - [x] 根因：`cstr.nil` / `cstr.copy` / `cstr.merge` 標籤為硬編碼字串，同函數內多次呼叫 RetCStrToStr 時標籤衝突
  - [x] 修復：改用單一 tmpIdx 作為所有暫存器與標籤的後綴（`cstr.nil.<id>` / `cstr.copy.<id>` / `cstr.merge.<id>`）

## Phase F: 替換 @strerror 為 Nolang 實現

- [x] Task F1: 在 os.no 中實現 strerror 函數
  - [x] 以 Nolang 查表實現，涵蓋 POSIX 標準 errno (1-40) 及常見網路 errno (98-113)
  - [x] 未知 errno 返回 `"Unknown error: " + errnum.to-str()`
  - [x] 移除 os.go 中 strerror 的 CLibCall BuiltinMethod
  - [x] 移除 decl.go 中 `declare i8* @strerror(i32)`
  - [x] 移除 os.no 中舊的 `; build-in (CLibCall: strerror)` 註釋塊（避免重複定義錯誤）

- [x] Task F2: 驗證
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./build/... ./builtin/... ./lexer/... ./parser/... ./lsp/...` 全部通過
  - [x] strerror 功能測試：errno 2/13/22/98/111/999 全部正確
  - [x] err.err-from-errno(2).msg == "No such file or directory"
  - [x] Bug 1+2 驗證：str == nil / str != nil / get-env(NULL) 全部正確

## Phase G: 替換 @strtod / @strtoll 為內部 LLVM 實現

- [x] Task G1: 實現 `@nolang.strtoll` 內部函數
  - [x] decl.go 新增 `define internal i64 @nolang.strtoll(i8* %s)` —— base-10 整數解析器
  - [x] 跳過前導空白（space/tab/newline/CR）
  - [x] 處理可選正負號
  - [x] 逐位讀取十進位數字累積
  - [x] 套用符號返回 i64

- [x] Task G2: 實現 `@nolang.strtod` 內部函數
  - [x] decl.go 新增 `define internal double @nolang.strtod(i8* %s)` —— 浮點數解析器
  - [x] 跳過前導空白，處理可選正負號
  - [x] 整數部分：acc = acc * 10 + digit
  - [x] 小數部分：acc += digit / div; div *= 10
  - [x] 指數部分：e/E + 可選符號 + 數字，使用 `@llvm.pow.f64(10.0, exp)` 計算
  - [x] 套用符號返回 double（使用 fneg）

- [x] Task G3: 更新 FFI 呼叫路徑
  - [x] call.go `ffi-cstr-at-int` 改用 `@nolang.strtoll`（原先呼叫未宣告的 @strtoll，為潛在連結錯誤）
  - [x] call.go `ffi-cstr-at-float` 改用 `@nolang.strtod`
  - [x] decl.go 移除 `declare double @strtod(i8*, i8**)`

- [x] Task G4: 驗證
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./build/... ./builtin/... ./lexer/... ./parser/... ./lsp/...` 全部通過
  - [x] `make package` 成功，產出 `bin/vscode-nolang-0.1.81.vsix`（3.73MB, 330 files）

# Task Dependencies
- [Task 4] 可與 [Task 1-3] 並行
- [Task 5] 可與 [Task 4] 並行
- [Task 6] 依賴 [Task 4] 和 [Task 5] 完成
- [Task 7-8] 可與 [Task 1-6] 並行
- [Task 9-13] 依賴所有前置 Task 完成
- [Task A/B] 為 Phase 1 驗證時發現的前置 bug，已順帶修復
