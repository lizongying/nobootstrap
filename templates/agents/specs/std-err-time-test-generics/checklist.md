# Checklist

## err 模組

- [ ] `src/std/err.no` 定義了 `err-code` 枚舉（至少 8 個變體）
- [ ] `src/std/err.no` 定義了 `error` 結構體（code i64 + msg str）
- [ ] `err-new` 函式能正確建立 error 結構體
- [ ] `err-from-errno` 能透過 strerror builtin 將 errno 轉為錯誤訊息
- [ ] `err-format` 能將 error 格式化為 `'[code] msg'` 字串
- [ ] `err-is` 能比對錯誤碼
- [ ] `err-msg` 和 `err-code-of` 能取出結構體欄位
- [ ] `no vet src/std/err.no` 通過

## time 模組

- [ ] `src/std/time.no` 的 `now-s` 正確呼叫 `now` builtin 回傳秒級時間戳
- [ ] `now-ms` 和 `now-us` 透過 gettimeofday builtin 正確回傳毫秒/微秒時間戳
- [ ] `now-ns` 透過 clock_gettime builtin 回傳奈秒時間戳
- [ ] `sleep-ms` 和 `sleep-us` 分別透過 usleep 正確睡眠
- [ ] `sleep-ns` 透過 nanosleep 正確睡眠
- [ ] `format-time` 使用 localtime + strftime 格式化時間
- [ ] `since-s`/`since-ms`/`since-us` 正確計算經過時間
- [ ] `format-duration` 能將秒數格式化為人類可讀字串（如 `'1h1m1s'`）
- [ ] `timer` 結構體有 start/stop/elapsed-ms/elapsed-us/elapsed-s 方法
- [ ] `no vet src/std/time.no` 通過

## 測試框架泛型化

- [ ] `assert-eq` 簽名為 `(a t, b t, msg str) (ok bool)` 而非固定 `(a i64, b i64, ...)`
- [ ] `assert-ne` 簽名為 `(a t, b t, msg str) (ok bool)`
- [ ] `assert-gt`/`assert-ge`/`assert-lt`/`assert-le` 簽名使用隱式泛型
- [ ] `assert-f64-eq`/`assert-f64-ne` 保留 epsilon 參數不變
- [ ] `assert-str-eq`/`assert-str-ne` 保留 `.eq()` 比較方式不變
- [ ] `runner.no` 新增 `test-run` 泛型函式
- [ ] `no vet src/test/assert.no` 通過
- [ ] `no vet src/test/runner.no` 通過

## 底層依賴

- [ ] `src/build/llvm/decl.go` 宣告了 `strerror`、`gettimeofday`、`usleep`、`nanosleep`、`clock_gettime`、`localtime`、`strftime`
- [ ] `src/builtin/os.go` 註冊了 `now-ms`、`now-us`、`now-ns`、`sleep-us`、`sleep-ns`、`strerror` builtins
- [ ] `make no` 編譯通過

## 測試驗證

- [x] `tests/err.no` 所有斷言通過
- [x] `tests/time.no` 所有斷言通過
- [x] `tests/generics.no` 所有斷言通過
- [ ] `make package` 成功產出 vsix
