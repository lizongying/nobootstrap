# Windows 完整相容性 Spec

## Why
Nolang 的 builder.go 已將 Windows target 設為 `windows-gnu`（MinGW-w64），但編譯器與標準庫的所有實作仍假設 POSIX 環境。剩餘 libc 函式在 Windows 上有名稱差異（`_open`/`_read`/`_stat` 等）、結構體佈局差異（`_stat64`）、完全不存在的 API（`fork`/`opendir`/`getuid` 等）、以及網路需 WSAStartup 初始化等問題。需要系統性修復以達成 Windows 完整相容。

## 架構決策（已確認）

1. **fork() 處理**：編譯時報錯 "fork not supported on Windows"，process.no 用 `#{win-*}` 提供替代 API
2. **目標 ABI**：MinGW-w64（`windows-gnu` target）。MinGW-w64 已提供部分 POSIX 相容（`gettimeofday`/`usleep`/`nanosleep`/`clock_gettime`/`pthread_create`/`pthread_join` 等）， libc 函式加底線前綴
3. **目錄操作**：新增 `win-find-first-file`/`win-find-next-file`/`win-find-close` ForwardFunc 內建，用 `#{win-*}` 在 os.no 路由
4. **網路初始化**：在 net.no 用 `#{win-*}` 註解自動呼叫 `win-wsa-startup` ForwardFunc

## MinGW-w64 相容性分析

### MinGW-w64 已提供（可直接使用，無需修改）
- `gettimeofday`, `usleep`, `nanosleep`, `clock_gettime`（libmingwex/libwinpthread）
- `pthread_create`, `pthread_join`（libwinpthread，需連結 `-lwinpthread` 或 `-pthread`）
- `system`, `getpid`, `exit`, `malloc`, `free`, `printf`, `sprintf`
- `fopen`, `fgets`, `fclose`, `rename`, `getenv`, `setenv`（MinGW-w64 有 setenv）
- `gethostname`（在 winsock2.h，需 WSAStartup）

### MinGW-w64 用底線前綴（需名稱映射）
- `open` → `_open`, `read` → `_read`, `write` → `_write`, `close` → `_close`
- `stat` → `_stat64`, `mkdir` → `_mkdir`, `chmod` → `_chmod`, `unlink` → `_unlink`
- `getcwd` → `_getcwd`, `chdir` → `_chdir`, `dup2` → `_dup2`
- `pipe` → `_pipe`, `execlp` → `_execlp`, `waitpid` → `_cwait`
- `setenv` 也可用 `_putenv`（MinGW-w64 兩者都有）
- `_errno()` 取代 `__error`/`__errno_location`

### MinGW-w64 不提供（需 stub 或替代）
- `fork` — 無等價物，編譯時報錯
- `getuid`/`getgid` — Windows 無 UID/GID 概念，返回 0
- `chown` — Windows 無檔案 owner，返回 0（success no-op）
- `utimensat` — Windows 用 SetFileTime，先以 no-op 返回 0
- `kill` — Windows 用 TerminateProcess，先以返回 -1 stub
- `getppid` — MinGW-w64 無，返回 0
- `opendir`/`readdir`/`closedir` — 雖 MinGW-w64 有 dirent.h wrapper，但結構體佈局不同；改用 FindFirstFile/FindNextFile/FindClose

## What Changes

### Go 層（編譯器）
- **decl.go**：用 `runtime.GOOS == "windows"` 分支生成 Windows 函式名（`_open`/`_stat` 等）
- **decl.go**：擴展 `statLayout()` 加入 Windows `_stat64` 佈局
- **decl.go**：擴展 `openWriteFlags()` 加入 Windows `_O_*` 旗標值
- **decl.go**：新增 Windows stub 函式（`nolang.win_getuid`/`nolang.win_getgid`/`nolang.win_chown`/`nolang.win_utimensat`/`nolang.win_kill`/`nolang.win_getppid` 全返回 0 或 -1）
- **decl.go**：新增 Windows errno 存取（`_errno()`）
- **call_stdlib.go**：為 stat 內建套用 Windows `_stat64` 佈局
- **call_stdlib.go**：新增 `win-find-first-file`/`win-find-next-file`/`win-find-close` ForwardFunc 實作
- **call_stdlib.go**：新增 `win-wsa-startup` ForwardFunc 實作
- **call_stdlib.go**：`process-fork` 在 Windows 上生成編譯錯誤（呼叫 `g.error()` 或生成 `@llvm.trap()`）
- **builder.go**：Windows 連結時加入 `-lws2_32 -lwinpthread` 連結器旗標
- **os.go**：`open-write` CLibCall 在 Windows 用底線前綴函式名

### Nolang 標準庫（.no 層）
- **fs.no**：`O-CREAT`/`O-TRUNC`/`O-APPEND`/`O-EXCL` 加入 `#{win-amd64}`/`#{win-arm64}` 分支
- **os.no**：`open-dir`/`read-dir`/`close-dir` 用 `#{win-*}` 路由到 `win-find-first-file`/`win-find-next-file`/`win-find-close`
- **os.no**：`get-uid`/`get-gid`/`chown`/`touch-file` 用 `#{win-*}` 提供 stub 實作
- **process.no**：`fork` 用 `#{win-*}` 報錯；`pipe`/`waitpid`/`exec` 用 `#{win-*}` 路由到底線前綴版本
- **net.no**：模組載入時用 `#{win-*}` 自動呼叫 `win-wsa-startup`

## Impact
- Affected specs: `fix-libc-cross-platform-compat`（前置工作，已完成）
- Affected code:
  - `src/build/llvm/decl.go` — 大量 Windows 分支
  - `src/build/llvm/call_stdlib.go` — stat 內建 + 新增 ForwardFunc
  - `src/build/builder.go` — 連結器旗標
  - `src/builtin/os.go` — open-write 函式名
  - `src/std/fs.no` — O_* 常數
  - `src/std/os.no` — 目錄/stub 路由
  - `src/std/process.no` — fork 報錯
  - `src/std/net.no` — WSAStartup 自動初始化

## ADDED Requirements

### Requirement: Windows libc 函式名稱映射
系統 SHALL 在 `runtime.GOOS == "windows"` 時，將 libc declare 與 CLibCall 的函式名改為 MinGW-w64 的底線前綴版本。

#### Scenario: Windows open-write
- **WHEN** 在 Windows 呼叫 `open-write('foo.txt')`
- **THEN** 生成的 LLVM IR 為 `call i32 @_open(i8* %path, i32 769, i32 420)`

#### Scenario: macOS open-write（回歸）
- **WHEN** 在 macOS 呼叫 `open-write('foo.txt')`
- **THEN** 生成的 LLVM IR 仍為 `call i32 @open(i8* %path, i32 1537, i32 420)`

### Requirement: Windows _stat64 結構佈局
系統 SHALL 在 Windows 上使用 `_stat64` 結構佈局：size=64、st_mode@16、st_uid@20（恆為 0）、st_gid@22（恆為 0）、st_size@32、st_mtime@48。

#### Scenario: Windows stat-size
- **WHEN** 在 Windows 呼叫 `stat-size('foo.txt')`
- **THEN** 生成的 IR 使用 `_stat64`、緩衝區 64 bytes、st_size 從位移 32 載入

### Requirement: Windows open() 旗標
系統 SHALL 在 Windows 使用 MinGW-w64 的 `_O_*` 旗標值：`_O_CREAT=256`、`_O_TRUNC=512`、`_O_APPEND=8`、`_O_EXCL=1024`。

#### Scenario: Windows O_WRONLY|O_CREAT|O_TRUNC
- **WHEN** 在 Windows 組合 `O_WRONLY|O_CREAT|O_TRUNC`
- **THEN** 值為 769（1+256+512）

### Requirement: Windows 目錄操作 ForwardFunc
系統 SHALL 新增三個 ForwardFunc 內建：`win-find-first-file`、`win-find-next-file`、`win-find-close`，分別呼叫 Windows `FindFirstFileA`/`FindNextFileA`/`FindClose`。

#### Scenario: Windows read-dir
- **WHEN** 在 Windows 呼叫 `open-dir('.')` 後 `read-dir(dirp)`
- **THEN** 透過 `#{win-*}` 路由到 `win-find-first-file`/`win-find-next-file`，讀取 `WIN32_FIND_DATA` 的 `cFileName` 欄位

### Requirement: Windows 網路自動初始化
系統 SHALL 在 net.no 模組載入時用 `#{win-*}` 註解自動呼叫 `win-wsa-startup` ForwardFunc，初始化 Winsock。

#### Scenario: Windows net-dial
- **WHEN** 在 Windows 呼叫 `net-dial('host', 80)`
- **THEN** WSAStartup 已在模組載入時執行，socket 呼叫可正常運作

### Requirement: Windows fork 編譯時報錯
系統 SHALL 在 Windows 上編譯 `process-fork` 時生成編譯錯誤 "fork not supported on Windows"。

#### Scenario: Windows fork
- **WHEN** 在 Windows 編譯包含 `fork()` 的 Nolang 程式
- **THEN** 編譯失敗，錯誤訊息為 "fork not supported on Windows, use process-spawn instead"

### Requirement: Windows stub 函式
系統 SHALL 為以下 POSIX-only 函式在 Windows 提供 stub：`getuid`→0、`getgid`→0、`getppid`→0、`chown`→0（no-op success）、`utimensat`→0（no-op success）、`kill`→-1（ENOSYS）。

#### Scenario: Windows get-uid
- **WHEN** 在 Windows 呼叫 `get-uid()`
- **THEN** 返回 0

### Requirement: Windows errno 存取
系統 SHALL 在 Windows 使用 `_errno()` 取代 `__error()`/`__errno_location()`。

#### Scenario: Windows get-errno
- **WHEN** 在 Windows 呼叫 `get-errno()`
- **THEN** 生成的 IR 為 `call i32* @_errno()`

## MODIFIED Requirements

### Requirement: statLayout() 函式
`statLayout()` SHALL 新增 Windows 分支，返回 `_stat64` 佈局：`{Size: 64, ModeOff: 16, UidOff: 20, GidOff: 22, MtimeOff: 48, SizeOff: 32}`。

### Requirement: openWriteFlags() 函式
`openWriteFlags()` SHALL 新增 Windows 分支，返回 769（`_O_WRONLY|_O_CREAT|_O_TRUNC`）。

### Requirement: fs.no O_* 常數
`O-CREAT`/`O-TRUNC`/`O-APPEND`/`O-EXCL` SHALL 新增 `#{win-amd64}`/`#{win-arm64}` 分支，使用 MinGW-w64 的 `_O_*` 值。

### Requirement: builder.go 連結器旗標
builder.go SHALL 在 Windows 連結時加入 `-lws2_32 -lwinpthread` 連結 Winsock 與 winpthreads 函式庫。

## REMOVED Requirements
無

## 驗證策略

1. **macOS 回歸測試**：修復後在 macOS 上執行 `make no` + `no vet` + `go test`，確認既有行為不變
2. **Windows 交叉編譯驗證**：`GOOS=windows GOARCH=amd64 go build ./...` 確認 Go 層可交叉編譯
3. **IR 檢查**：編譯簡單 Nolang 程式，檢查生成的 IR 在 Windows target 下使用正確函式名與結構佈局
4. **平台常數單元測試**：擴展 `TestStatLayout` / `TestOpenWriteFlags` 涵蓋 Windows
5. **Windows 實機測試**：如可在 Windows 環境執行，測試 `is-dir`/`stat-size`/`open-write`/`net-dial` 等內建
