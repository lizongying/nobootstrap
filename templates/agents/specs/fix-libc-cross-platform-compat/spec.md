# 剩餘 libc 跨平台兼容性修復 Spec

## Why
前一階段（replace-libc-with-nolang）完成後，剩餘的 libc 函式多為 POSIX syscall，理論上跨平台相容。但實際掃描發現：**多處硬編碼 macOS arm64 特定的常數與結構體佈局**，在 Linux（amd64/arm64）上會產生錯誤結果甚至崩潰。需要系統性修復以真正達成跨平台兼容。

## 已掃描的潛在問題清單

### 嚴重問題（功能錯誤）

1. **`struct stat` 佈局硬編碼 macOS arm64**
   - 緩衝區大小 `144` bytes（macOS arm64）；Linux 為 `128` bytes
   - `st_mode` 位移 `4`（macOS）；Linux x86_64 為位移 `24`、Linux arm64 為位移 `24`
   - `st_uid` 位移 `16`（macOS）；Linux 為位移 `28`
   - `st_gid` 位移 `20`（macOS）；Linux 為位移 `32`
   - `st_mtime` 位移 `48`（macOS timespec）；Linux 為位移 `66`（stat::st_mtim.tv_sec，需確認）
   - `st_size` 位移 `96`（macOS arm64）；Linux x86_64 為位移 `48`、Linux arm64 為位移 `48`
   - 受影響內建：`is-dir`、`is-file`、`stat-file`、`stat-dir`、`stat-size`/`file-size`、`stat-mode`、`stat-uid`、`stat-gid`、`stat-mtime`、`read-file`（內部用 stat 取大小）

2. **`open()` 旗標硬編碼 macOS 值**
   - `open-write` 內建：`FixedArgs: {1: "1537", 2: "420"}`
     - `1537` = macOS `O_WRONLY|O_CREAT|O_TRUNC`（1+512+1024）
     - Linux 為 `577`（1+64+512）
   - `write-file` 內建（call_stdlib.go:1095）：同樣硬編碼 `1537`
   - `420` = 0o644 檔案權限（跨平台通用，OK）
   - `open-read` 用 `0` = `O_RDONLY`（跨平台通用，OK）

3. **fs.no 的 `O_*` 常數為 macOS 值**
   - `O-CREAT = 512`（macOS）；Linux 為 `64`
   - `O-TRUNC = 1024`（macOS）；Linux 為 `512`
   - `O-APPEND = 8`（macOS）；Linux 為 `1024`
   - `O-EXCL = 2048`（macOS）；Linux 為 `128`
   - `O-RDONLY/O-WRONLY/O-RDWR = 0/1/2`（跨平台通用，OK）
   - 受影響：`file.open` 方法在 Linux 上組合出的旗標值完全錯誤

### 已正確處理的項目（無需變更）

- **errno 存取**：decl.go 已用 `runtime.GOOS == "darwin"` 分支處理 `__error` vs `__errno_location`
- **`AT_FDCWD = -2`**：跨平台通用
- **`S_IFDIR = 16384` / `S_IFREG = 32768`**：POSIX 標準，跨平台通用
- **檔案權限 0o644 = 420**：跨平台通用
- **`usleep` / `nanosleep` / `clock_gettime` / `gettimeofday`**：POSIX 標準，跨平台通用
- **網路 syscall（socket/bind/connect/...）**：POSIX 標準，跨平台通用
- **行程 syscall（fork/pipe/waitpid/exec/dup2/kill/getppid/system）**：POSIX 標準，跨平台通用
- **記憶體/IO（malloc/free/read/write/close/fopen/fgets/fclose）**：POSIX 標準，跨平台通用
- **環境變數（getenv/setenv）**：POSIX 標準，跨平台通用

### 不在範圍內

- **Windows 相容性**：fork/pipe/waitpid 等 POSIX syscall 在 Windows 不存在，需要完全不同的實作路徑（如 Windows process API）。此為獨立的大型工作，不在本次 spec 範圍內。本次專注於 macOS ↔ Linux 相容性。

## What Changes

- **在 decl.go 新增平台特定的 stat 佈局常數**：透過 `runtime.GOOS` + `runtime.GOARCH` 選擇正確的位移與大小
- **在 call_stdlib.go 為所有 stat 相關內建套用平台特定位移**：`is-dir`/`is-file`/`stat-file`/`stat-dir`/`stat-size`/`stat-mode`/`stat-uid`/`stat-gid`/`stat-mtime`/`read-file`
- **在 os.go 為 `open-write` 內建使用平台特定旗標**：macOS 用 1537、Linux 用 577
- **在 call_stdlib.go 為 `write-file` 內建使用平台特定旗標**
- **在 fs.no 為 `O-CREAT`/`O-TRUNC`/`O-APPEND`/`O-EXCL` 使用平台條件定義**：利用 `#{mac-amd64}`/`#{mac-arm64}`/`#{linux-amd64}`/`#{linux-arm64}` 平台註解

## Impact
- Affected specs: replace-libc-with-nolang（前置工作，已完成）
- Affected code:
  - `src/build/llvm/decl.go` — 新增平台常數定義函式
  - `src/build/llvm/call_stdlib.go` — 10+ 處 stat 硬編碼位移改用平台常數；1 處 write-file 旗標
  - `src/builtin/os.go` — `open-write` CLibCall 的 `FixedArgs[1]` 改為平台特定值
  - `src/std/fs.no` — `O-CREAT`/`O-TRUNC`/`O-APPEND`/`O-EXCL` 改用平台註解

## ADDED Requirements

### Requirement: 平台特定的 stat 結構體佈局
系統 SHALL 根據 `runtime.GOOS` + `runtime.GOARCH` 提供正確的 `struct stat` 佈局常數（大小與欄位位移），涵蓋 macOS arm64、macOS amd64、Linux arm64、Linux amd64。

#### Scenario: macOS arm64 stat 佈局
- **WHEN** 在 macOS arm64 編譯
- **THEN** stat 緩衝區為 144 bytes，st_mode 位移 4、st_uid 位移 16、st_gid 位移 20、st_mtime 位移 48、st_size 位移 96

#### Scenario: Linux x86_64 stat 佈局
- **WHEN** 在 Linux amd64 編譯
- **THEN** stat 緩衝區為 128 bytes，st_mode 位移 24、st_uid 位移 28、st_gid 位移 32、st_mtime 位移 66（或對應 st_mtim.tv_sec）、st_size 位移 48

#### Scenario: Linux arm64 stat 佈局
- **WHEN** 在 Linux arm64 編譯
- **THEN** stat 緩衝區為 128 bytes，欄位位移與 Linux amd64 相同（kernel 統一 ABI）

### Requirement: 平台特定的 open() 旗標
系統 SHALL 根據 `runtime.GOOS` 提供正確的 `O_WRONLY|O_CREAT|O_TRUNC` 組合值：macOS 為 1537，Linux 為 577。

#### Scenario: macOS open-write
- **WHEN** 在 macOS 呼叫 `open-write('foo.txt')`
- **THEN** 生成的 LLVM IR 為 `call i32 @open(i8* %path, i32 1537, i32 420)`

#### Scenario: Linux open-write
- **WHEN** 在 Linux 呼叫 `open-write('foo.txt')`
- **THEN** 生成的 LLVM IR 為 `call i32 @open(i8* %path, i32 577, i32 420)`

### Requirement: fs.no 的平台特定 O_* 常數
系統 SHALL 在 fs.no 中使用平台註解定義 `O-CREAT`/`O-TRUNC`/`O-APPEND`/`O-EXCL`，使每個平台編譯時選用正確值。

#### Scenario: macOS O-CREAT
- **WHEN** 在 macOS 編譯 fs.no
- **THEN** `O-CREAT` 解析為 512

#### Scenario: Linux O-CREAT
- **WHEN** 在 Linux 編譯 fs.no
- **THEN** `O-CREAT` 解析為 64

## MODIFIED Requirements

### Requirement: stat 相關內建函式
所有 stat 相關內建函式（is-dir、is-file、stat-file、stat-dir、stat-size、stat-mode、stat-uid、stat-gid、stat-mtime、read-file）SHALL 使用平台特定的 stat 佈局常數，不再硬編碼 macOS arm64 位移。

### Requirement: open-write 與 write-file 內建
`open-write` 與 `write-file` 內建 SHALL 使用平台特定的 `O_WRONLY|O_CREAT|O_TRUNC` 組合值，不再硬編碼 1537。

## REMOVED Requirements
無（本次為修復既有 bug，不移除功能）

## 驗證策略

1. **macOS 回歸測試**：修復後在 macOS arm64 上執行 `make no` + `no vet ./src/std` + `go test ./...`，確認既有行為不變
2. **Linux 編譯驗證**：透過 `GOOS=linux GOARCH=amd64 go build` 確認 Go 層可交叉編譯
3. **Linux 功能驗證**：如可在 Linux 環境執行，測試 `is-dir`/`stat-size`/`open-write` 等內建回傳正確值
4. **平台常數單元測試**：為新增的平台常數選擇函式編寫 Go 單元測試
