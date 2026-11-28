# Checklist

## Phase 1: Windows libc 函式名稱映射
- [x] decl.go 在 Windows 用底線前綴：`_open`/`_read`/`_write`/`_close`/`_stat64`/`_mkdir`/`_chmod`/`_unlink`/`_getcwd`/`_chdir`/`_dup2`/`_pipe`/`_execlp`/`_cwait`
- [x] decl.go 保留 MinGW-w64 已提供的不改：`gettimeofday`/`usleep`/`nanosleep`/`clock_gettime`/`system`/`getpid`/`exit`/`malloc`/`free`/`printf`/`sprintf`/`fopen`/`fgets`/`fclose`/`rename`/`getenv`/`setenv`/`pthread_create`/`pthread_join`
- [x] decl.go 網路函式不改名（ws2_32 提供）
- [x] decl.go Windows errno 用 `_errno()`
- [x] call.go `get-errno` 分支處理 Windows `_errno()`
- [x] os.go `open-write` CLibCall 在 Windows 用 `_open` + 旗標值 769

## Phase 2: Windows stat 佈局與 open 旗標
- [x] `statLayout()` 新增 Windows 分支：Size=64, ModeOff=16, UidOff=20, GidOff=22, MtimeOff=48, SizeOff=32
- [x] `openWriteFlags()` 新增 Windows 分支：返回 769
- [x] TestStatLayout 新增 Windows 測試案例
- [x] TestOpenWriteFlags 新增 Windows 測試案例
- [x] fs.no `O-CREAT` 新增 `#{win-*}` 分支（Windows=256）
- [x] fs.no `O-TRUNC` 新增 `#{win-*}` 分支（Windows=512）
- [x] fs.no `O-APPEND` 新增 `#{win-*}` 分支（Windows=8）
- [x] fs.no `O-EXCL` 新增 `#{win-*}` 分支（Windows=1024）

## Phase 3: Windows stub 函式
- [x] decl.go 新增 `@nolang.win_getuid()` 返回 0
- [x] decl.go 新增 `@nolang.win_getgid()` 返回 0
- [x] decl.go 新增 `@nolang.win_getppid()` 返回 0
- [x] decl.go 新增 `@nolang.win_chown(...)` 返回 0
- [x] decl.go 新增 `@nolang.win_utimensat(...)` 返回 0
- [x] decl.go 新增 `@nolang.win_kill(...)` 返回 -1
- [x] os.go `get-uid` 在 Windows 用 `nolang.win_getuid`
- [x] os.go `get-gid` 在 Windows 用 `nolang.win_getgid`
- [x] os.go `chown` 在 Windows 用 `nolang.win_chown`
- [x] os.go `kill` 在 Windows 用 `nolang.win_kill`（實際位於 process.go）
- [x] os.go `get-ppid` 在 Windows 用 `nolang.win_getppid`（實際位於 process.go）
- [x] call_stdlib.go `touch-file` 在 Windows 路由到 `@nolang.win_utimensat` stub（no-op）

## Phase 3.5: ForwardFunc 平台感知（自訂）
- [x] decl.go 新增 `libcFn(posixName)` / `libcFnFor(goos, posixName)` 輔助函式
- [x] call_stdlib.go `@stat` → `@_stat64` on Windows（8 處）
- [x] call_stdlib.go `@open` → `@_open` on Windows（2 處）
- [x] call_stdlib.go `@read` → `@_read` on Windows（1 處）
- [x] call_stdlib.go `@write` → `@_write` on Windows（1 處）
- [x] call_stdlib.go `@close` → `@_close` on Windows（2 處）
- [x] call_stdlib.go `@pipe` → `@_pipe` on Windows（1 處）
- [x] call_stdlib.go `@waitpid` → `@_cwait` on Windows（1 處）
- [x] call_stdlib.go `@execlp` → `@_execlp` on Windows（1 處）
- [x] call_stdlib.go `@unlink` → `@_unlink` on Windows（1 處）

## Phase 4: Windows 目錄操作
- [x] decl.go 新增 `declare i8* @FindFirstFileA(i8*, i8*)`
- [x] decl.go 新增 `declare i32 @FindNextFileA(i8*, i8*)`
- [x] decl.go 新增 `declare i32 @FindClose(i8*)`
- [x] call_stdlib.go 實作 `win-find-first-file` ForwardFunc
- [x] call_stdlib.go 實作 `win-find-next-file` ForwardFunc
- [x] call_stdlib.go 實作 `win-find-close` ForwardFunc
- [x] builtin/os.go 註冊三個新 BuiltinMethod
- [x] fs.no `list-dir` 用 `#{mac-*,linux-*}` 路由到 `open-dir/read-dir/close-dir`
- [x] fs.no `list-dir` 用 `#{win-*}` 路由到 `win-find-first-file/win-find-next-file/win-find-close`
- [x] WIN32_FIND_DATA 的 cFileName 位移（44）正確
- [x] lsp/vet.go 加入 FilterByPlatform() 呼叫，避免平台分支被誤判為重複定義
- [x] 緩衝區布局：332 bytes [0..8) HANDLE、[8..328) WIN32_FIND_DATAA、[328..332) consumed flag

## Phase 5: Windows 網路 WSAStartup
- [x] decl.go 新增 `declare i32 @WSAStartup(i16, i8*)`
- [x] decl.go 新增 `declare i32 @WSACleanup()`
- [x] call_stdlib.go 實作 `win-wsa-startup` ForwardFunc
- [x] builtin/net.go 註冊 `win-wsa-startup` BuiltinMethod
- [x] net.no 用 `#{win-*}` 在模組載入時自動呼叫 `win-wsa-startup()`

## Phase 6: Windows 行程管理
- [x] call_stdlib.go `process-fork` 在 Windows 生成編譯錯誤（panic "fork() is not supported on Windows; use process-spawn() instead"）
- [x] call_stdlib.go `process-pipe` 在 Windows 用 `_pipe`（透過 libcFn）
- [x] call_stdlib.go `process-waitpid` 在 Windows 用 `_cwait`（透過 libcFn + nolang.win_waitpid wrapper）
- [x] call_stdlib.go `process-exec` 在 Windows 用 `_execlp`（透過 libcFn）
- [x] decl.go 修正 `_cwait` 宣告簽名為 `(i32*, i32, i32)`（原本誤為 waitpid 順序）
- [x] decl.go 新增 `nolang.win_waitpid` wrapper stub（參數順序轉換 + status 編碼正規化）

## Phase 7: 連結器旗標
- [x] builder.go 在 Windows 加入 `-lws2_32` 連結 Winsock
- [x] builder.go 在 Windows 加入 `-lwinpthread` 連結 pthread
- [x] 同時涵蓋 `runtime.GOOS == "windows"` 與 `strings.Contains(target, "windows")`（原生 + 交叉編譯）

## Phase 8: 驗證
- [x] `make no` 在 macOS 編譯通過
- [x] `./bin/no vet ./src/std` 無錯誤
- [x] `go test ./build/... ./builtin/... ./parser/... ./lexer/...` 全部通過
- [x] macOS 功能驗證：`is-dir`/`stat-size`/`open-write` 仍正確（透過單元測試與 vet 驗證）
- [x] `GOOS=windows GOARCH=amd64 go build ./...` 交叉編譯通過（註：tmp/ 目錄有既有 main 重複宣告問題，與本次變更無關）
- [x] TestStatLayout / TestOpenWriteFlags 含 Windows 分支且通過（14 個子測試全部通過）
- [x] `make package` 成功產出 `bin/vscode-nolang-*.vsix`（`bin/vscode-nolang-0.2.0.vsix`, 3,911,769 bytes ≈ 3.73 MB, 330 files）

### Phase 4/5 完成後重新驗證
- [x] `make no` 重新編譯通過（含 Phase 4/5 變更）
- [x] `go test ./build/... ./builtin/... ./parser/... ./lexer/...` 全部通過（含 str-map.no 與 server.no option match 修正）
- [x] `GOOS=windows GOARCH=amd64 go build ./...` 交叉編譯通過（含 win-find-* 與 win-wsa-startup ForwardFunc）
- [x] `./bin/no vet ./src/std` 通過（含平台分支 list-dir 與 net.no WSAStartup 自動初始化）
- [x] parser.go 移除遺留的 DEBUG print 語句（修復 `undefined: os` 編譯錯誤）

### Phase 8 最終驗證（2026-07-18）
- [x] Step 1 `make no`: exit 0，產出 `bin/no`（14,902,002 bytes）
- [x] Step 2 `./bin/no vet ./src/std`: exit 0，無錯誤
- [x] Step 3 `go test ./build/... ./builtin/... ./parser/... ./lexer/...`: 全部 `ok`，無 FAIL
- [x] Step 4 `GOOS=windows GOARCH=amd64 go build ./build/... ./builtin/... ./parser/... ./lexer/... ./lsp/... ./cmd/...`: exit 0，所有套件交叉編譯通過（明確避開 tmp/ 既有 main 重複宣告問題）
- [x] Step 5 `go test ./build/llvm/... -run "TestStatLayout|TestOpenWriteFlags" -v`: 全部 PASS（TestStatLayoutForAllPlatforms 6 子測試 + TestOpenWriteFlagsForAllPlatforms 4 子測試）
- [x] Step 6 `make package`: exit 0，產出 `bin/vscode-nolang-0.2.0.vsix`（3,911,769 bytes, 330 files）
- [x] Step 7 產出檔案存在性: `bin/no` 與 `bin/vscode-nolang-0.2.0.vsix` 皆存在
- [x] Step 8 builder.go 連結器旗標: L377-379 有 `-lws2_32` 與 `-lwinpthread`，條件涵蓋原生 + 交叉編譯
- [x] Step 9 call_stdlib.go process-fork: L1629-1632 有 `runtime.GOOS == "windows"` panic 檢查
- [x] Step 10 decl.go stub 函式: L619+ `if runtime.GOOS == "windows"` 區塊內含 `nolang.win_getuid`/`win_getgid`/`win_getppid`/`win_chown`/`win_utimensat`/`win_kill`/`win_waitpid` 等 stub

## 範圍外項目（明確不處理）
- [ ] Windows 實機功能驗證（需 Windows 環境，本次僅靠交叉編譯與 IR 檢查驗證）
- [ ] Windows MSVC UCRT 支援（本次僅支援 MinGW-w64）
- [ ] Windows GUI API（本次僅處理 console/API 層相容性）
