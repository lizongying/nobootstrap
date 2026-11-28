# Tasks

## Phase 1: 平台常數基礎設施

- [x] Task 1: 在 decl.go 新增平台特定的 stat 佈局常數
  - [x] 新增 `statLayout()` 函式，根據 `runtime.GOOS` + `runtime.GOARCH` 返回 struct{ size, modeOff, uidOff, gidOff, mtimeOff, sizeOff int64 }
  - [x] macOS arm64/amd64: size=144, modeOff=4, uidOff=16, gidOff=20, mtimeOff=48, sizeOff=96
  - [x] Linux amd64/arm64: size=128, modeOff=24, uidOff=28, gidOff=32, mtimeOff=66（或查驗後修正）, sizeOff=48
  - [x] 新增對應單元測試 `TestStatLayout`

- [x] Task 2: 在 decl.go 新增平台特定的 open 旗標常數
  - [x] 新增 `openWriteFlags()` 函式，返回 `O_WRONLY|O_CREAT|O_TRUNC` 組合值
  - [x] macOS: 1537（1+512+1024）
  - [x] Linux: 577（1+64+512）
  - [x] 新增對應單元測試 `TestOpenWriteFlags`

## Phase 2: 修復 stat 相關內建（call_stdlib.go）

- [x] Task 3: 修復 `is-dir` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `4` 改為呼叫 `statLayout()`
  - [x] S_IFDIR=16384 保留不變（跨平台通用）

- [x] Task 4: 修復 `is-file` / `stat-file` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `4` 改為呼叫 `statLayout()`
  - [x] S_IFREG=32768 保留不變

- [x] Task 5: 修復 `stat-size` / `file-size` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `96` 改為呼叫 `statLayout()`

- [x] Task 6: 修復 `stat-mode` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `4` 改為呼叫 `statLayout()`

- [x] Task 7: 修復 `stat-uid` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `16` 改為呼叫 `statLayout()`

- [x] Task 8: 修復 `stat-gid` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `20` 改為呼叫 `statLayout()`

- [x] Task 9: 修復 `stat-mtime` 內建使用平台 stat 佈局
  - [x] 將硬編碼 `144`、位移 `48` 改為呼叫 `statLayout()`
  - [x] 注意：Linux 使用 `st_mtim.tv_sec`（與 macOS `st_mtimespec.tv_sec` 結構對齊但位移不同）

- [x] Task 10: 修復 `read-file` 內建的 stat 呼叫使用平台佈局
  - [x] 將硬編碼 `144` 改為呼叫 `statLayout()`（read-file 內部呼叫 stat 取得檔案大小）
  - [x] 同步檢查 st_size 位移是否也需修改

- [x] Task 11: 修復 `stat-dir` 內建（如使用 stat 結構）
  - [x] 檢查 stat-dir 是否使用 stat 結構，若是則同步修復

## Phase 3: 修復 open() 旗標硬編碼

- [x] Task 12: 修復 os.go `open-write` CLibCall 的 FixedArgs[1]
  - [x] 將硬編碼 `"1537"` 改為呼叫 `openWriteFlags()` 轉字串
  - [x] 驗證 macOS 上仍為 1537

- [x] Task 13: 修復 call_stdlib.go `write-file` 內建的硬編碼旗標
  - [x] 將 `i32 1537` 改為使用 `openWriteFlags()` 的回傳值
  - [x] 驗證 macOS 上仍為 1537

## Phase 4: 修復 fs.no 的 O_* 常數

- [x] Task 14: 在 fs.no 用平台註解定義 `O-CREAT`
  - [x] 使用 `#{mac-amd64}` / `#{mac-arm64}` 定義 macOS 值 512
  - [x] 使用 `#{linux-amd64}` / `#{linux-arm64}` 定義 Linux 值 64
  - [x] 驗證 `no vet ./src/std` 在 macOS 仍通過

- [x] Task 15: 在 fs.no 用平台註解定義 `O-TRUNC`
  - [x] macOS: 1024，Linux: 512

- [x] Task 16: 在 fs.no 用平台註解定義 `O-APPEND`
  - [x] macOS: 8，Linux: 1024

- [x] Task 17: 在 fs.no 用平台註解定義 `O-EXCL`
  - [x] macOS: 2048，Linux: 128

## Phase 5: 驗證

- [x] Task 18: macOS 回歸測試
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./builtin/... ./build/... ./parser/... ./lexer/... ./lsp/...` 全部通過
  - [x] 測試 `is-dir('.')` / `is-file('README.md')` / `stat-size('Makefile')` 在 macOS 仍回傳正確值
  - [x] 測試 `open-write('/tmp/test.txt')` 在 macOS 仍可正確寫入

- [x] Task 19: Linux 交叉編譯驗證
  - [x] `GOOS=linux GOARCH=amd64 go build ./...` 確認 Go 層可交叉編譯
  - [x] 檢查生成的 IR 中 stat 位移與 open 旗標使用 Linux 值

- [x] Task 20: 平台常數單元測試
  - [x] 為 `statLayout()` 撰寫單元測試（mock 不同 GOOS/GOARCH）
  - [x] 為 `openWriteFlags()` 撰寫單元測試
  - [x] 執行 `go test ./build/...` 確認通過

- [x] Task 21: `make package` 產出 VSCode 擴充套件
  - [x] 確認 `make package` 成功
  - [x] 確認產出 `bin/vscode-nolang-*.vsix`

# Task Dependencies

- [Task 1, 2] 為基礎設施，必須先完成
- [Task 3-11] 依賴 [Task 1]；彼此可並行修復
- [Task 12-13] 依賴 [Task 2]
- [Task 14-17] 與其他 Task 無依賴，可並行
- [Task 18-21] 依賴所有前置 Task 完成
