# Checklist

- [x] parser 對 `for i=0, i < 5, i++ { }` 形式可成功解析
- [x] parser 對向後相容 `for i=0; i < 5; i++ { }` 仍可解析並輸出 warning
- [x] formatter 輸出 C-style for 循環使用 `,` 分隔
- [x] tests/test_all.no 中的 for 循環已改為 `,`
- [x] tests/test_for3.no 中的 for 循環已改為 `,`
- [x] test/bench/fib.no 中的 for 循環已改為 `,`
- [x] test/bench/fib_noprint.no 中的 for 循環已改為 `,`
- [x] `make no` 編譯成功
- [x] `./bin/no vet src/std/` 無錯誤
- [x] `./bin/no vet tests/test_for3.no` 無錯誤
- [x] `cd src && go test ./...` 全部通過
- [x] parser_test.go 中新增 `,` 形式的測試案例
- [x] formatter_test.go 中更新 C-style for 循環輸出測試
