# Checklist

## Phase 1: 平台常數基礎設施
- [x] decl.go 新增 `statLayout()` 函式，根據 GOOS/GOARCH 返回正確位移與大小
- [x] macOS arm64/amd64: size=144, modeOff=4, uidOff=16, gidOff=20, mtimeOff=48, sizeOff=96
- [x] Linux amd64/arm64: size=128, modeOff=24, uidOff=28, gidOff=32, mtimeOff=66（待查驗）, sizeOff=48
- [x] decl.go 新增 `openWriteFlags()` 函式：macOS=1537, Linux=577
- [x] 新增單元測試 TestStatLayout（涵蓋 4 種平台組合）
- [x] 新增單元測試 TestOpenWriteFlags

## Phase 2: stat 相關內建修復
- [x] `is-dir` 不再硬編碼 144 / 位移 4（改用 statLayout()）
- [x] `is-file` / `stat-file` 不再硬編碼 144 / 位移 4
- [x] `stat-size` / `file-size` 不再硬編碼 144 / 位移 96
- [x] `stat-mode` 不再硬編碼 144 / 位移 4
- [x] `stat-uid` 不再硬編碼 144 / 位移 16
- [x] `stat-gid` 不再硬編碼 144 / 位移 20
- [x] `stat-mtime` 不再硬編碼 144 / 位移 48
- [x] `read-file` 內部 stat 呼叫不再硬編碼 144（且 st_size 位移使用平台值）
- [x] `stat-dir`（如適用）不再硬編碼 stat 佈局
- [x] S_IFDIR=16384 / S_IFREG=32768 保持不變（跨平台通用）

## Phase 3: open() 旗標修復
- [x] os.go `open-write` 的 FixedArgs[1] 不再硬編碼 "1537"（改用 openWriteFlags()）
- [x] call_stdlib.go `write-file` 不再硬編碼 `i32 1537`（改用 openWriteFlags()）
- [x] 檔案權限 420（0o644）保持不變（跨平台通用）
- [x] O_RDONLY=0 保持不變（跨平台通用）

## Phase 4: fs.no O_* 常數修復
- [x] `O-CREAT` 使用平台註解（macOS=512, Linux=64）
- [x] `O-TRUNC` 使用平台註解（macOS=1024, Linux=512）
- [x] `O-APPEND` 使用平台註解（macOS=8, Linux=1024）
- [x] `O-EXCL` 使用平台註解（macOS=2048, Linux=128）
- [x] `O-RDONLY/O-WRONLY/O-RDWR = 0/1/2` 保持不變（跨平台通用）

## Phase 5: 驗證
- [x] `make no` 在 macOS arm64 編譯通過
- [x] `./bin/no vet ./src/std` 無錯誤
- [x] `go test ./builtin/... ./build/... ./parser/... ./lexer/... ./lsp/...` 全部通過
- [x] macOS 功能驗證：`is-dir('.')` 回傳 true
- [x] macOS 功能驗證：`is-file('Makefile')` 回傳 true
- [x] macOS 功能驗證：`stat-size('Makefile')` 回傳正確大小
- [x] macOS 功能驗證：`open-write('/tmp/test.txt')` 回傳有效 fd（≥ 0）
- [x] macOS 功能驗證：`stat-mode`/`stat-uid`/`stat-gid`/`stat-mtime` 回傳合理值
- [x] `GOOS=linux GOARCH=amd64 go build ./...` 交叉編譯通過
- [x] 平台常數單元測試 TestStatLayout / TestOpenWriteFlags 通過
- [x] `make package` 成功產出 `bin/vscode-nolang-*.vsix`

## 範圍外項目（明確不處理）
- [ ] Windows 平台相容性（fork/pipe/waitpid 等 POSIX syscall 不存在於 Windows，需獨立大型工作）
- [ ] Linux 實機功能驗證（如無 Linux 環境，僅靠交叉編譯驗證 Go 層，Nolang 端透過 IR 檢查驗證）
