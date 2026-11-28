# Tasks

- [x] Task 1: 修改 parser 支援 `,` 作為 for 循環分隔符
  - [x] 1.1: 在 `src/parser/parser.go` 的 `parseForStatement` 中，將 `SEMICOLON` 檢查改為同時接受 `SEMICOLON` 和 `COMMA`
  - [x] 1.2: 當使用 `;` 時，輸出 deprecation warning 提示用戶改用 `,`
  - [x] 1.3: 在 `src/parser/parser_test.go` 中新增測試案例，驗證 `,` 形式能正確解析

- [x] Task 2: 修改 formatter 輸出 `,` 作為 for 循環分隔符
  - [x] 2.1: 在 `src/fmt/formatter.go` 的 `formatForStatement` 中，將 C-style for 循環的輸出從 `;` 改為 `,`
  - [x] 2.2: 在 `src/fmt/formatter_test.go` 中新增/更新測試，驗證輸出格式正確

- [x] Task 3: 更新 .no 文件中的 for 循環
  - [x] 3.1: 修改 `tests/test_all.no` L57：`for i=0, i < 5, i++ {`
  - [x] 3.2: 修改 `tests/test_for3.no` L2：`for i=0, i2 < 5, i3++ {`
  - [x] 3.3: 修改 `test/bench/fib.no` L15：`for iter = 0, iter < 10000000, iter++ {`
  - [x] 3.4: 修改 `test/bench/fib_noprint.no` L17：`for iter = 0, iter < 10000000, iter++ {`

- [x] Task 4: 驗證
  - [x] 4.1: 執行 `make no` 確認編譯通過
  - [x] 4.2: 執行 `./bin/no vet` 確認所有 `.no` 文件語法正確
  - [x] 4.3: 執行 `cd src && go test ./...` 確認所有 Go 測試通過
  - [x] 4.4: 執行 `cd src && go test ./fmt/...` 確認 formatter 測試通過
  - [x] 4.5: 執行 `cd src && go test ./parser/...` 確認 parser 測試通過

# Task Dependencies

- [Task 2] depends on [Task 1]
- [Task 3] depends on [Task 1]
- [Task 4] depends on [Task 1, Task 2, Task 3]
