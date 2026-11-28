# Tasks

- [x] Task 1: 新增 `moduleArrayElemTypes` 欄位到 Generator struct
  - [x] SubTask 1.1: 在 `src/build/llvm/generator.go` Generator struct 新增 `moduleArrayElemTypes map[string]string` 欄位
  - [x] SubTask 1.2: 在 `Generate` 函數中於 `collectVarDecls` 後將 `arrayElemTypes` 複製到 `moduleArrayElemTypes`
- [x] Task 2: 在 `generateFunctionDefinition` 加入 arrayElemTypes 作用域隔離
  - [x] SubTask 2.1: 在 `src/build/llvm/stmt.go` 的 `generateFunctionDefinition` 中重置 `g.arrayElemTypes` 為空 map
  - [x] SubTask 2.2: 從 `g.moduleArrayElemTypes` 還原模組級項目
- [x] Task 3: 在 `generateMainFunction` 加入 arrayElemTypes 作用域隔離
  - [x] SubTask 3.1: 在 `src/build/llvm/stmt.go` 的 `generateMainFunction` 中重置 `g.arrayElemTypes`
  - [x] SubTask 3.2: 從 `g.moduleArrayElemTypes` 還原模組級項目
- [x] Task 4: 移除 `call.go` 中的 DEBUG print
  - [x] SubTask 4.1: 移除 `src/build/llvm/call.go` 第 2847 行的 `DEBUG vec-push` debug print（同時移除已不再使用的 `os` import）
- [x] Task 5: 驗證 benchmarks-no 全部 13 個 benchmark 編譯成功
  - [x] SubTask 5.1: 執行 `./bin/no build` 對每個 benchmark 編譯
  - [x] SubTask 5.2: 確認所有編譯成功，無 LLVM IR 錯誤
- [x] Task 6: 回歸測試
  - [x] SubTask 6.1: 執行 `go test -count=1 ./parser/... ./build/... ./lsp/...`
  - [x] SubTask 6.2: 確認所有既有測試通過，無回歸
- [x] Task 7: 重建二進位檔
  - [x] SubTask 7.1: 執行 `make no` 重建 `no` 二進位
  - [x] SubTask 7.2: 執行 `make lsp` 重建 LSP 二進位

# Task Dependencies
- [Task 2], [Task 3] 依賴 [Task 1]（需先有 `moduleArrayElemTypes` 欄位）
- [Task 5], [Task 6], [Task 7] 依賴 [Task 4]（需先清理 debug print）
- [Task 5] 與 [Task 6] 可並行
