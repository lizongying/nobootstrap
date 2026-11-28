# Tasks

- [x] Task 1: 在 `src/build/builder.go` 新增 `VetFile` 函數
  - [x] 1.1: 實作 `VetFile(inputPath string, opts BuildOptions) error`，複用 `BuildFile` 的路徑解析與套件載入邏輯
  - [x] 1.2: 讀取原始碼後，呼叫 `NewTranspiler(pkg).Compile(source)` 進行解析與編譯
  - [x] 1.3: 若 `Compile` 成功，丟棄產生的 LLVM IR（不寫入檔案）；若失敗，回傳錯誤
- [x] Task 2: 在 `src/cmd/no/main.go` 新增 `vetCommand` 與 switch case
  - [x] 2.1: 新增 `vetCommand(args []string)` 函數，解析引數並呼叫 `nbuild.VetFile`
  - [x] 2.2: 在 `main()` 的 switch 中加入 `case "vet"`
  - [x] 2.3: 在 `printUsage()` 中加入 `no vet` 的說明段落
- [x] Task 3: 編譯並驗證
  - [x] 3.1: 執行 `make no` 確認編譯通過
  - [x] 3.2: 對正確語法的 `.no` 檔案執行 `no vet`，確認 exit code 0
  - [x] 3.3: 對有語法錯誤的 `.no` 檔案執行 `no vet`，確認 exit code 1 且輸出錯誤訊息

# Task Dependencies
- [Task 2] depends on [Task 1]
- [Task 3] depends on [Task 2]
