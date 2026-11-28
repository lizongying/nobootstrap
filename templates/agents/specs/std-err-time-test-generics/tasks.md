# Tasks

- [ ] Task 1: 新增 C 函數宣告與 builtins（err + time 底層依賴）
  - [ ] SubTask 1.1: 在 `src/build/llvm/decl.go` 新增 C 函數宣告：`strerror`、`gettimeofday`、`usleep`、`nanosleep`、`clock_gettime`、`localtime`、`strftime`
  - [ ] SubTask 1.2: 在 `src/builtin/os.go` 新增 builtins：`now-ms`（gettimeofday）、`now-us`（gettimeofday）、`now-ns`（clock_gettime）、`sleep-us`（usleep）、`sleep-ns`（nanosleep）、`strerror`（strerror）
  - [ ] SubTask 1.3: `make no` 確認編譯通過

- [ ] Task 2: 設計並實作 err 模組（src/std/err.no）
  - [ ] SubTask 2.1: 定義 `err-code` 簡單枚舉（OK=0, NOT-FOUND=1, PERMISSION=2, IO=3, TIMEOUT=4, PARSE=5, INVALID=6, OVERFLOW=7）
  - [ ] SubTask 2.2: 定義 `error` 結構體（code i64, msg str）
  - [ ] SubTask 2.3: 實作函式：`err-new`、`err-from-errno`、`err-format`、`err-is`、`err-msg`、`err-code-of`
  - [ ] SubTask 2.4: `no vet src/std/err.no` 驗證無錯誤

- [ ] Task 3: 完善時間模組（src/std/time.no）
  - [ ] SubTask 3.1: 實作現有桩函式：`now-s`、`now-ms`、`now-us`、`sleep-ms`、`sleep-us`、`duration-between`、`duration-ms-between`
  - [ ] SubTask 3.2: 改寫 `format-time` 使用 `localtime` + `strftime` builtin
  - [ ] SubTask 3.3: 新增方法：`now-ns`、`since-s`、`since-ms`、`since-us`、`sleep-ns`、`format-duration`
  - [ ] SubTask 3.4: 新增 `timer` 結構體與方法：`timer.start`、`timer.stop`、`timer.elapsed-ms`、`timer.elapsed-us`、`timer.elapsed-s`
  - [ ] SubTask 3.5: `no vet src/std/time.no` 驗證無錯誤

- [ ] Task 4: 測試框架泛型化（src/test/）
  - [ ] SubTask 4.1: 修改 `src/test/assert.no`，將 `assert-eq`/`assert-ne` 改為隱式泛型 `(a t, b t, msg str)`
  - [ ] SubTask 4.2: 將 `assert-gt`/`assert-ge`/`assert-lt`/`assert-le` 改為隱式泛型
  - [ ] SubTask 4.3: 保留 `assert-f64-eq`/`assert-f64-ne`/`assert-str-eq`/`assert-str-ne` 不變
  - [ ] SubTask 4.4: 在 `src/test/runner.no` 新增泛型 `test-run = (name str, fn ()) (passed i64, failed i64)`
  - [ ] SubTask 4.5: `no vet src/test/assert.no` 和 `no vet src/test/runner.no` 驗證無錯誤

- [x] Task 5: 撰寫測試驗證
  - [x] SubTask 5.1: 建立 `tests/err.no` 測試 err 模組所有函式
  - [x] SubTask 5.2: 建立 `tests/time.no` 測試時間模組所有函式
  - [x] SubTask 5.3: 建立 `tests/generics.no` 測試泛型斷言函式
  - [x] SubTask 5.4: 執行所有測試確認通過

- [ ] Task 6: 構建交付物
  - [ ] SubTask 6.1: `make no` 確認編譯
  - [ ] SubTask 6.2: `make package` 構建交付物

# Task Dependencies
- [Task 2] depends on [Task 1]（err-from-errno 需要 strerror builtin）
- [Task 3] depends on [Task 1]（time 函式需要 gettimeofday/usleep 等 builtin）
- [Task 4] 無依賴，可與 Task 2/3 並行
- [Task 5] depends on [Task 2], [Task 3], [Task 4]
- [Task 6] depends on [Task 5]
