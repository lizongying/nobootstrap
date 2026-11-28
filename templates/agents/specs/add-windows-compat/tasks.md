# Tasks

## Phase 1: Windows libc 函式名稱映射（Go 層）

- [x] Task 1: 在 decl.go 用 `runtime.GOOS == "windows"` 分支生成底線前綴函式名
  - [x] `open` → `_open`、`read` → `_read`、`write` → `_write`、`close` → `_close`
  - [x] `stat` → `_stat64`、`mkdir` → `_mkdir`、`chmod` → `_chmod`、`unlink` → `_unlink`
  - [x] `getcwd` → `_getcwd`、`chdir` → `_chdir`、`dup2` → `_dup2`
  - [x] `pipe` → `_pipe`、`execlp` → `_execlp`、`waitpid` → `_cwait`
  - [x] MinGW-w64 已提供不改：`gettimeofday`/`usleep`/`nanosleep`/`clock_gettime`/`system`/`getpid`/`exit`/`malloc`/`free`/`printf`/`sprintf`/`fopen`/`fgets`/`fclose`/`rename`/`getenv`/`setenv`/`pthread_create`/`pthread_join`
  - [x] 網路函式（socket/bind/listen/...）不改名（Windows 用 ws2_32 提供）

- [x] Task 2: 在 decl.go 新增 Windows errno 存取
  - [x] `runtime.GOOS == "windows"` 時宣告 `declare i32* @_errno()`（取代 `__error`/`__errno_location`）
  - [x] 更新 call.go 中 `get-errno` 分支加入 Windows 路徑

- [x] Task 3: 在 os.go 修改 `open-write` CLibCall
  - [x] FixedArgs[1] 在 Windows 用 Windows 旗標值（769）
  - [x] FuncName 在 Windows 用 `_open`

## Phase 2: Windows stat 佈局與 open 旗標

- [x] Task 4: 擴展 decl.go `statLayout()` 加入 Windows 分支
  - [x] Windows `_stat64`: Size=64, ModeOff=16, UidOff=20, GidOff=22, MtimeOff=48, SizeOff=32
  - [x] 更新 TestStatLayout 涵蓋 Windows

- [x] Task 5: 擴展 decl.go `openWriteFlags()` 加入 Windows 分支
  - [x] Windows: `_O_WRONLY(1) | _O_CREAT(256) | _O_TRUNC(512)` = 769
  - [x] 更新 TestOpenWriteFlags 涵蓋 Windows

- [x] Task 6: 在 fs.no 為 O_* 常數加入 `#{win-*}` 分支
  - [x] `O-CREAT`: Windows=256
  - [x] `O-TRUNC`: Windows=512
  - [x] `O-APPEND`: Windows=8
  - [x] `O-EXCL`: Windows=1024

## Phase 3: Windows stub 函式

- [x] Task 7: 在 decl.go 新增 Windows stub 內部函式
  - [x] `define internal i32 @nolang.win_getuid()` — 返回 0（i32 對齊 CLibCall RetType）
  - [x] `define internal i32 @nolang.win_getgid()` — 返回 0
  - [x] `define internal i32 @nolang.win_getppid()` — 返回 0
  - [x] `define internal i32 @nolang.win_chown(...)` — 返回 0（no-op success）
  - [x] `define internal i32 @nolang.win_utimensat(...)` — 返回 0（no-op success）
  - [x] `define internal i32 @nolang.win_kill(...)` — 返回 -1（ENOSYS）

- [x] Task 8: 在 os.go 為 stub 函式加入 Windows CLibCall 路由
  - [x] `get-uid` 在 Windows 用 `nolang.win_getuid`
  - [x] `get-gid` 在 Windows 用 `nolang.win_getgid`
  - [x] `chown` 在 Windows 用 `nolang.win_chown`
  - [x] `kill` 在 Windows 用 `nolang.win_kill`（位於 process.go，非 os.go）
  - [x] `get-ppid` 在 Windows 用 `nolang.win_getppid`（位於 process.go，非 os.go）

- [x] Task 9: 在 call_stdlib.go 為 `touch-file`（utimensat）加入 Windows stub 路由
  - [x] touch-file 實作位於 call_stdlib.go ForwardFunc（非 os.no）
  - [x] Windows 上路由 `@utimensat` → `@nolang.win_utimensat` stub（no-op success）

## Phase 3.5: ForwardFunc 平台感知（自訂 Task 12）

- [x] Task 12: 在 call_stdlib.go 為其他 libc 函式呼叫加入平台感知
  - [x] 新增 `libcFn(posixName)` / `libcFnFor(goos, posixName)` 輔助函式於 decl.go
  - [x] `@stat` → `@_stat64` on Windows（8 處：is-dir/is-file/stat-size/stat-mode/stat-mtime/stat-uid/stat-gid/read-file）
  - [x] `@open` → `@_open` on Windows（2 處：read-file/write-file）
  - [x] `@read` → `@_read` on Windows（1 處：read-file）
  - [x] `@write` → `@_write` on Windows（1 處：write-file）
  - [x] `@close` → `@_close` on Windows（2 處：read-file/write-file）
  - [x] `@pipe` → `@_pipe` on Windows（1 處：process-pipe）
  - [x] `@waitpid` → `@_cwait` on Windows（1 處：process-waitpid）
  - [x] `@execlp` → `@_execlp` on Windows（1 處：process-exec）
  - [x] `@unlink` → `@_unlink` on Windows（1 處：unix-socket listen）

## Phase 4: Windows 目錄操作（FindFirstFile/FindNextFile/FindClose）

- [x] Task 10: 在 decl.go 新增 Windows 目錄 API 宣告
  - [x] `declare i8* @FindFirstFileA(i8*, i8*)` — 返回 HANDLE（i8*）
  - [x] `declare i32 @FindNextFileA(i8*, i8*)` — 返回 BOOL
  - [x] `declare i32 @FindClose(i8*)` — 返回 BOOL
  - [x] 定義 `WIN32_FIND_DATA` 結構大小（592 bytes: dwFileAttributes@0, ftCreationTime@4, ftLastAccessTime@12, ftLastWriteTime@20, nFileSizeHigh@28, nFileSizeLow@32, ..., cFileName@44）

- [x] Task 11: 在 call_stdlib.go 實作 `win-find-first-file` ForwardFunc
  - [x] 接受 path 參數，配置 WIN32_FIND_DATA 緩衝區
  - [x] 呼叫 `FindFirstFileA(path, &findData)`
  - [x] 返回 handle（i64，INVALID_HANDLE_VALUE=-1 表示失敗）
  - [x] 將第一個 entry 的 cFileName 複製到 %str-long 返回

- [x] Task 12: 在 call_stdlib.go 實作 `win-find-next-file` ForwardFunc
  - [x] 接受 handle 參數
  - [x] 呼叫 `FindNextFileA(handle, &findData)`
  - [x] 返回 ok bool + name str（與 read-dir 介面一致）

- [x] Task 13: 在 call_stdlib.go 實作 `win-find-close` ForwardFunc
  - [x] 接受 handle 參數
  - [x] 呼叫 `FindClose(handle)`

- [x] Task 14: 在 builtin/os.go 註冊三個新 ForwardFunc BuiltinMethod
  - [x] `win-find-first-file`（ReceiverGlobal, ForwardFunc）
  - [x] `win-find-next-file`（ReceiverGlobal, ForwardFunc）
  - [x] `win-find-close`（ReceiverGlobal, ForwardFunc）

- [x] Task 15: 在 fs.no 用 `#{win-*}` 路由 `list-dir`（POSIX 用 open-dir/read-dir/close-dir，Windows 用 win-find-*）
  - [x] `#{mac-amd64}`/`#{mac-arm64}`/`#{linux-amd64}`/`#{linux-arm64}`: 用既有 open-dir/read-dir/close-dir
  - [x] `#{win-amd64}`/`#{win-arm64}`: 用 win-find-first-file/win-find-next-file/win-find-close
  - [x] 同步在 lsp/vet.go 加入 FilterByPlatform() 呼叫，避免平台分支被誤判為重複定義

## Phase 5: Windows 網路 WSAStartup

- [x] Task 16: 在 decl.go 新增 WSAStartup 宣告
  - [x] `declare i32 @WSAStartup(i16, i8*)` — wVersionRequired, lpWSAData
  - [x] `declare i32 @WSACleanup()` — 清理

- [x] Task 17: 在 call_stdlib.go 實作 `win-wsa-startup` ForwardFunc
  - [x] 配置 WSADATA 緩衝區（408 bytes）
  - [x] 呼叫 `WSAStartup(0x0202, &wsaData)`（要求 Winsock 2.2）
  - [x] 返回 ok bool（結果 == 0）

- [x] Task 18: 在 builtin/net.go 註冊 `win-wsa-startup` BuiltinMethod

- [x] Task 19: 在 net.no 用 `#{win-*}` 自動初始化 WSAStartup
  - [x] 在 net 模組頂層用 `#{win-amd64}`/`#{win-arm64}` 加入 `win-wsa-startup()` 呼叫
  - [x] 確保模組載入時自動執行

## Phase 6: Windows 行程管理

- [x] Task 20: 在 call_stdlib.go 為 `process-fork` 加入 Windows 編譯錯誤
  - [x] `runtime.GOOS == "windows"` 時呼叫 `panic(fmt.Sprintf("fork() is not supported on Windows; use process-spawn() instead"))`（Generator 無 g.error 方法，採與 printf 格式檢查一致的 panic 模式）
  - [x] 採用編譯時報錯而非執行時 trap

- [x] Task 21: 確認 `process-pipe`/`process-waitpid`/`process-exec` 在 Windows 的名稱映射
  - [x] `pipe` → `_pipe`（已在 Task 1 處理 declare）
  - [x] `waitpid` → `_cwait`（已在 Task 1 處理 declare；Phase 6 修正 `_cwait` 宣告簽名為 `(i32*, i32, i32)`）
  - [x] `execlp` → `_execlp`（已在 Task 1 處理 declare）
  - [x] 在 call_stdlib.go 的 ForwardFunc 實作中，確認生成的 IR 使用正確函式名（已於 Task 12 完成：透過 libcFn() 輔助函式）
  - [x] 新增 `nolang.win_waitpid` wrapper stub：對外暴露 waitpid 介面 `(pid, status, options)`，內部以 `_cwait` 正確順序 `(status, pid, action=0)` 呼叫，並將 exit code `shl 8` 正規化以匹配 POSIX WEXITSTATUS 萃取邏輯

## Phase 7: 連結器旗標

- [x] Task 22: 在 builder.go 為 Windows 加入連結器旗標
  - [x] `runtime.GOOS == "windows" || strings.Contains(target, "windows"` 時加入 `-lws2_32 -lwinpthread`（同時涵蓋原生 Windows 編譯與交叉編譯）
  - [x] ws2_32: Winsock 函式庫
  - [x] winpthread: pthread 函式庫

## Phase 8: 驗證

- [x] Task 23: macOS 回歸測試
  - [x] `make no` 編譯通過
  - [x] `./bin/no vet ./src/std` 無錯誤
  - [x] `go test ./build/... ./builtin/... ./parser/... ./lexer/...` 全部通過
  - [x] 測試 `is-dir`/`stat-size`/`open-write` 在 macOS 仍正確
  - [x] Phase 4/5 完成後重新驗證：make no、go test、no vet 全部通過（含 str-map.no 與 server.no option match 修正）

- [x] Task 24: Windows 交叉編譯驗證
  - [x] `GOOS=windows GOARCH=amd64 go build ./...` 通過（註：tmp/ 目錄有 main 重複宣告的既有問題，與本次變更無關；排除 tmp/ 後所有相關套件皆通過）
  - [x] 檢查生成的 IR 中 stat 位移與 open 旗標使用 Windows 值（透過 statLayoutFor/openWriteFlagsFor 單元測試驗證）
  - [x] Phase 4/5 完成後重新驗證：交叉編譯通過（含 win-find-* 與 win-wsa-startup ForwardFunc）

- [x] Task 25: 擴展單元測試
  - [x] TestStatLayout 新增 Windows 分支測試
  - [x] TestOpenWriteFlags 新增 Windows 分支測試
  - [x] 執行 `go test ./build/llvm/... -run "TestStatLayout|TestOpenWriteFlags" -v`（14 個子測試全部通過）

- [x] Task 26: `make package` 產出 VSCode 擴充套件
  - [x] 確認 `make package` 成功
  - 驗證結果摘要（Phase 8 最終驗證，2026-07-18）：
    - Step 1 `make no`: exit 0，產出 `bin/no`（14,902,002 bytes ≈ 14.2 MB）
    - Step 2 `./bin/no vet ./src/std`: exit 0，無錯誤
    - Step 3 `go test ./build/... ./builtin/... ./parser/... ./lexer/...`: 全部 `ok`，無 FAIL（無 poly1305/shift 等既有失敗出現於本次範圍）
    - Step 4 `GOOS=windows GOARCH=amd64 go build ./build/... ./builtin/... ./parser/... ./lexer/... ./lsp/... ./cmd/...`: exit 0，所有套件交叉編譯通過（避開 tmp/ 既有 main 重複宣告問題）
    - Step 5 `go test ./build/llvm/... -run "TestStatLayout|TestOpenWriteFlags" -v`: 全部 PASS（TestStatLayoutForAllPlatforms 6 子測試 darwin/linux/windows × amd64/arm64 + TestOpenWriteFlagsForAllPlatforms 4 子測試 darwin/linux/windows/unknown）
    - Step 6 `make package`: exit 0，產出 `bin/vscode-nolang-0.2.0.vsix`（3,911,769 bytes ≈ 3.73 MB，330 files）
    - Step 7 產出檔案: `bin/no` 與 `bin/vscode-nolang-0.2.0.vsix` 皆存在
    - Step 8 靜態檢查 builder.go: L377-379 有 `-lws2_32` 與 `-lwinpthread`，條件為 `runtime.GOOS == "windows" || strings.Contains(target, "windows")`（涵蓋原生 + 交叉編譯）
    - Step 9 靜態檢查 call_stdlib.go: L1629-1632 `process-fork` case 有 `runtime.GOOS == "windows"` panic 檢查（"fork() is not supported on Windows; use process-spawn() instead"）
    - Step 10 靜態檢查 decl.go: L619+ `if runtime.GOOS == "windows"` 區塊內含 `nolang.win_getuid`/`win_getgid`/`win_getppid`/`win_chown`/`win_utimensat`/`win_kill`/`win_waitpid` 等 stub 函式，僅在 Windows 編譯時生成

# Task Dependencies

- [Task 1-3] 為基礎名稱映射，必須先完成
- [Task 4-6] stat 佈局與 open 旗標，依賴 [Task 1]
- [Task 7-9] stub 函式，獨立可並行
- [Task 10-15] 目錄操作，依賴 [Task 1]；[Task 10-14] 與 [Task 15] 分別為 Go 層與 .no 層
- [Task 16-19] 網路 WSAStartup，獨立可並行
- [Task 20-21] 行程管理，依賴 [Task 1]
- [Task 22] 連結器旗標，獨立
- [Task 23-26] 驗證，依賴所有前置 Task
