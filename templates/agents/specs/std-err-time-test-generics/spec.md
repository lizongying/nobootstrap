# std-err-time-test-generics Spec

## Why

Nolang 缺少結構化的錯誤處理模組（`src/std/err.no` 為空檔），時間模組（`src/std/time.no`）的函式皆為未實作的註解桩，測試框架（`src/test/`）的斷言函式僅支援固定型別（i64/f64/str），無法泛型複用。需要：(1) 設計 err 模組提供結構化錯誤，(2) 完善時間模組增加實用方法，(3) 測試框架改用泛型方法。

## What Changes

### err 模組（src/std/err.no）
- 新增 `error` 結構體（code i64 + msg str）
- 新增 `err-code` 簡單枚舉（OK / NOT-FOUND / PERMISSION / IO / TIMEOUT / PARSE / INVALID / OVERFLOW）
- 新增函式：`err-new`、`err-from-errno`、`err-format`、`err-is`、`err-msg`、`err-code-of`
- 在 `src/builtin/os.go` 新增 `strerror` builtin
- 在 `src/build/llvm/decl.go` 新增 `strerror` C 函數宣告

### time 模組完善（src/std/time.no）
- 實作現有桩函式：`now-s`、`now-ms`、`now-us`、`sleep-ms`、`sleep-us`、`duration-between`、`duration-ms-between`
- 改寫 `format-time` 使用 `localtime` + `strftime`
- 新增方法：`now-ns`（奈秒）、`since-s`/`since-ms`/`since-us`（經過時間）、`sleep-ns`、`format-duration`（人類可讀時長）
- 新增 `timer` 結構體（start i64 + end i64）與方法：`timer.start`、`timer.stop`、`timer.elapsed-ms`、`timer.elapsed-us`
- 在 `src/builtin/os.go` 新增 builtins：`now-ms`、`now-us`、`now-ns`、`sleep-us`、`sleep-ns`
- 在 `src/build/llvm/decl.go` 新增 C 函數宣告：`gettimeofday`、`usleep`、`nanosleep`、`clock_gettime`、`localtime`、`strftime`

### 測試框架泛型化（src/test/）
- `assert.no`：將 `assert-eq`/`assert-ne` 改為隱式泛型 `(a t, b t, msg str)`，支援任意支援 `==`/`!=` 的型別
- `assert.no`：將 `assert-gt`/`assert-ge`/`assert-lt`/`assert-le` 改為隱式泛型
- 保留 `assert-f64-eq`/`assert-f64-ne`（浮點需要 epsilon）
- 保留 `assert-str-eq`/`assert-str-ne`（字串需要 `.eq()` 方法）
- `runner.no`：新增泛型 `test-run = (name str, fn ()) (passed i64, failed i64)` 簡化測試調用

## Impact
- Affected code: `src/std/err.no`、`src/std/time.no`、`src/test/assert.no`、`src/test/runner.no`、`src/builtin/os.go`、`src/build/llvm/decl.go`
- 新增 C 函數依賴：`strerror`、`gettimeofday`、`usleep`、`nanosleep`、`clock_gettime`、`localtime`、`strftime`
- **BREAKING**：`assert-eq`/`assert-ne` 等函式簽名從 `(a i64, b i64, msg str)` 改為 `(a t, b t, msg str)`，呼叫端不需變更（型別自動推斷）

## ADDED Requirements

### Requirement: err 模組結構化錯誤

系統 SHALL 提供 `error` 結構體與 `err-code` 枚舉，用於封裝錯誤碼與訊息。

#### Scenario: 建立錯誤
- **WHEN** 呼叫 `err-new(err-code.IO, 'disk full')`
- **THEN** 回傳 `error{ code: 2, msg: 'disk full' }`

#### Scenario: 從 errno 建立錯誤
- **WHEN** 呼叫 `err-from-errno(13)`（EACCES）
- **THEN** 回傳 `error{ code: 1, msg: 'Permission denied' }`

#### Scenario: 格式化錯誤
- **WHEN** 呼叫 `err-format(e)`，其中 `e = err-new(err-code.TIMEOUT, 'timed out')`
- **THEN** 回傳字串 `'[2] timed out'`

#### Scenario: 檢查錯誤碼
- **WHEN** 呼叫 `err-is(e, err-code.IO)`
- **THEN** 回傳 `true` 若 `e.code == err-code.IO`

### Requirement: time 模組完整實作

系統 SHALL 實作所有時間函式，並新增 timer 結構體與奈秒精度方法。

#### Scenario: 取得毫秒時間戳
- **WHEN** 呼叫 `now-ms()`
- **THEN** 回傳当前 Unix 毫秒時間戳（i64）

#### Scenario: 計時器
- **WHEN** 依序呼叫 `timer.start()`、`sleep-ms(100)`、`timer.stop()`、`timer.elapsed-ms()`
- **THEN** 回傳值 >= 100

#### Scenario: 格式化時長
- **WHEN** 呼叫 `format-duration(3661000)`（3661 秒 = 1h 1m 1s）
- **THEN** 回傳 `'1h1m1s'`

### Requirement: 測試框架泛型化

系統 SHALL 提供泛型斷言函式，使用隱式泛型參數 `t` 支援任意可比較型別。

#### Scenario: 泛型整數相等
- **WHEN** 呼叫 `assert-eq(42, 42, 'test')`
- **THEN** 回傳 `ok = true`

#### Scenario: 泛型布林相等
- **WHEN** 呼叫 `assert-eq(true, true, 'test')`
- **THEN** 回傳 `ok = true`

#### Scenario: 泛型測試執行
- **WHEN** 呼叫 `test-run('my-test', my-test-fn)`
- **THEN** 執行測試函式並回傳 `(passed, failed)` 計數
