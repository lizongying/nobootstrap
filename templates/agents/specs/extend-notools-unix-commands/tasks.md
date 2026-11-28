# Tasks

- [x] Task 0: Batch 0 已完成的命令（约 40 个，07-28 之前）
  - [x] SubTask 0.1: 文本类 `basename`/`dirname`/`true`/`false`/`yes`/`seq`/`tac`/`rev`/`nl`/`paste`/`fold`/`expand`/`unexpand`/`comm`/`join`/`tsort`/`shuf`/`factor`/`expr`/`column`/`fmt`/`pr`/`clear`
  - [x] SubTask 0.2: 文件类 `realpath`/`readlink`/`mktemp`/`tempfile`/`mkfifo`/`rename`/`file`
  - [x] SubTask 0.3: 系统类 `uname`/`hostname`/`id`/`groups`/`env`/`printenv`/`arch`/`nproc`/`getconf`/`tty`/`uptime`
  - [x] SubTask 0.4: 进程类 `kill`/`pkill`/`killall`/`pgrep`/`pidof`/`nohup`/`timeout`
  - [x] SubTask 0.5: 编码类 `od`/`xxd`/`hexdump`/`base32`/`cksum`/`sum`
  - [x] SubTask 0.6: 时间类 `cal`
  - [x] SubTask 0.7: 标准库 `fs.realpath`/`fs.readlink`/`fs.mkstemp`/`fs.mkdtemp`/`fs.mkfifo`/`fs.utime`/`os.geteuid`/`os.getegid`/`os.getgroups`/`os.uname`/`os.sysconf`/`os.num-cpu`/`os.signal`/`os.ttyname`/`process.list-all`/`process.find-by-name`/`fs.detect-type`

- [ ] Task 1: Batch 1 标准库扩展（no 仓库侧）
  - [ ] SubTask 1.1: `src/std/fs.no` 新增 `link`/`rmdir`/`mknod`/`truncate`/`sync`/`lstat` 声明
  - [ ] SubTask 1.2: `src/build/llvm/call_stdlib.go` 新增上述 fs 函数 builtin（CLibCall/ForwardFunc）
  - [ ] SubTask 1.3: `src/std/os.no` 新增 `getlogin`/`gethostid`/`setpriority`/`getpriority`/`setsid`/`flock`/`sysctl`/`getdomainname`/`syslog` 声明
  - [ ] SubTask 1.4: `src/build/llvm/call_stdlib.go` 新增上述 os 函数 builtin
  - [ ] SubTask 1.5: `src/std/process.no` 扩展 `spawn`/`wait`
  - [ ] SubTask 1.6: `src/std/net.no` 扩展 `ifconfig`/`route-list`/`arp-list`
  - [ ] SubTask 1.7: 新增 `src/std/crypto/blake2.no`（BLAKE2b/BLAKE2s）
  - [ ] SubTask 1.8: 可选新增 `src/std/crypto/deflate.no`（DEFLATE 压缩/解压）
  - [ ] SubTask 1.9: 可选新增 `src/std/iconv.no`（UTF-8/GBK/Shift_JIS 等常用编码转换）
  - [ ] SubTask 1.10: `make no` + `no vet` 验证标准库无新增错误
  - [ ] SubTask 1.11: `tests/` 下补充最小测试文件验证关键函数（fs.link/fs.truncate/os.setpriority/os.flock/process.spawn/blake2b）行为

- [ ] Task 2: Batch 1 文本/数据格式化类命令
  - [ ] SubTask 2.1: `b2sum`（用 `crypto/blake2`，支持 `-l` 长度选项）
  - [ ] SubTask 2.2: `basenc`（`--base32`/`--base64`/`--base64url`/`--hex`/`--z85`，`-d` 解码）
  - [ ] SubTask 2.3: `csplit`（按行号/正则分割，`-f`/`-b`/`-n` 前缀/格式/位数）
  - [ ] SubTask 2.4: `split`（`-l` 行数/`-b` 字节/`-C` 行字节，`-a` 后缀长度，`-d` 数字后缀）
  - [ ] SubTask 2.5: `numfmt`（`--to=si`/`--to=iec`/`--from=si`/`--from=iec`，`--suffix`/`--padding`）
  - [ ] SubTask 2.6: `dd`（`if`/`of`/`bs`/`count`/`skip`/`seek`/`status`）
  - [ ] SubTask 2.7: `shred`（`-n` 次数/`-u` 删除/`-z` 填零）
  - [ ] SubTask 2.8: `truncate`（`-s` 大小/`-r` 参考文件，需 `fs.truncate`）
  - [ ] SubTask 2.9: 可选 `ptx`（排列索引）
  - [ ] SubTask 2.10: `md5sum`/`sha1sum`/`sha224sum`/`sha256sum`/`sha384sum`/`sha512sum`（复用现有 md5/sha1/sha224/sha256/sha384/sha512，输出 `<hash>  <file>` 格式，`-c` 校验模式读 checksum 文件，`--tag` BSD 格式，纯 Nolang）
  - [ ] SubTask 2.11: `printf`（POSIX `printf(1)` 语义，支持 `%d`/`%s`/`%x`/`%o`/`%c`/`%%`/`\n`/`\t` 转义，纯 Nolang；注意：此为命令实现，不与 Nolang 内建 printf 冲突）
  - [ ] SubTask 2.12: 可选 `stdbuf`（需 `process.spawn` + setvbuf，`-i`/`-o`/`-e` 缓冲模式）

- [ ] Task 2b: Batch 1 文本比较类命令（diffutils 等效，纯 Nolang）
  - [ ] SubTask 2b.1: 实现 `src/diffengine.no` 共享 Myers diff 算法（LCS-based 行级 diff，返回操作序列）
  - [ ] SubTask 2b.2: `diff`（`-u` unified/`-c` context/`-r` 递归/`-q` 仅判断/`-y` 并排/`-i`/`-w`/`-B` 选项，复用 diffengine）
  - [ ] SubTask 2b.3: `cmp`（`-l`/`-s` 选项，逐字节比较，输出首个差异位置）
  - [ ] SubTask 2b.4: `sdiff`（`-w`/`-l`/`-o` 选项，并排显示，复用 diffengine）
  - [ ] SubTask 2b.5: 可选 `diff3`（三路合并，`-m`/`-A`/`-E`/`-T` 选项）

- [ ] Task 2c: Batch 1 参数构建类命令
  - [ ] SubTask 2c.1: `xargs`（`-I` 替换串/`-n` 每行参数数/`-P` 并发/`-0` NUL 分隔/`-t` 跟踪/`-r` 不运行/`-s`/`-L` 选项，需 `process.spawn`）

- [ ] Task 3: Batch 1 文件/路径类命令
  - [ ] SubTask 3.1: `link`（用 `fs.link`）
  - [ ] SubTask 3.2: `unlink`（封装 `fs.remove`）
  - [ ] SubTask 3.3: `install`（`-m` 权限/`-o` owner/`-g` group/`-d` 目录，纯 Nolang + fs.chmod）
  - [ ] SubTask 3.4: `rmdir`（用 `fs.rmdir`，`-p` 递归）
  - [ ] SubTask 3.5: `dir`/`vdir`（复用 ls，调整默认列输出）
  - [ ] SubTask 3.6: `dircolors`（输出 LS_COLORS 默认配置，`-b`/`-c` shell 格式）
  - [ ] SubTask 3.7: `mknod`（用 `fs.mknod`，Linux 主，macOS 优雅降级）
  - [ ] SubTask 3.8: `pathchk`（`-p`/`-P`/`--portability` 路径合法性检查）
  - [ ] SubTask 3.9: `namei`（用 `fs.lstat` 逐级解析，`-m`/`-l`/`-x` 选项）
  - [ ] SubTask 3.10: `sync`（用 `fs.sync`）
  - [ ] SubTask 3.11: `hardlink`（用 `fs.link` + 目录遍历，`-c` 比较内容/`-v` 详细）
  - [ ] SubTask 3.12: 扩展 `touch` 支持 `-d`/`-r`（用 `fs.utime`，已在 Batch 0 部分实现）
  - [ ] SubTask 3.13: `which`（解析 PATH 环境变量，逐目录 fs.stat 查找可执行文件，`-a` 列出所有匹配，纯 Nolang）
  - [ ] SubTask 3.14: `whereis`（PATH + 标准目录 `/usr/bin`/`/usr/local/bin`/`/usr/share/man` 扫描，`-b`/`-m`/`-s` 限定类型，纯 Nolang）
  - [ ] SubTask 3.15: 可选 `locate`（读取 `~/.notools/locatedb` 简单文本数据库，`-i`/`-r`/`-c`/`-n` 选项，纯 Nolang）
  - [ ] SubTask 3.16: 可选 `updatedb`（遍历根目录 fs.walk 写入 `~/.notools/locatedb`，`-f`/`-e`/`-U`/`--prunepaths` 选项，纯 Nolang）

- [ ] Task 4: Batch 1 系统信息类命令
  - [ ] SubTask 4.1: `logname`（用 `os.getlogin`）
  - [ ] SubTask 4.2: `hostid`（用 `os.gethostid` 或 hostname 哈希）
  - [ ] SubTask 4.3: `free`（Linux 解析 `/proc/meminfo`，macOS 用 `sysctl` + `vm_stat`，`-b`/`-k`/`-m`/`-g` 单位）
  - [ ] SubTask 4.4: `vmstat`（Linux 解析 `/proc/stat`，macOS 用 `sysctl`，`-s`/`-d`/`-w` 选项）
  - [ ] SubTask 4.5: `pmap`（Linux 读 `/proc/<pid>/maps`，macOS 用 `proc_pidinfo`，`-x`/`-q` 选项）
  - [ ] SubTask 4.6: `lsof`（Linux 读 `/proc/<pid>/fd/*`，macOS 用 `proc_pidinfo`，`-i`/`-p`/`-u` 过滤）
  - [ ] SubTask 4.7: `lspci`（Linux 读 `/sys/bus/pci/devices/`，`-v`/`-k`/`-nn` 选项）
  - [ ] SubTask 4.8: `lsusb`（Linux 读 `/sys/bus/usb/devices/`，`-v`/`-d`/`-s` 选项）
  - [ ] SubTask 4.9: `dmesg`（Linux 读 `/dev/kmsg`，macOS 读 `/var/log/system.log`，`-T`/`-d` 选项）
  - [ ] SubTask 4.10: `sysctl`（用 `os.sysctl`，`-a`/`-w`/`-n`/`-e` 选项）
  - [ ] SubTask 4.11: `ifconfig`（用 `net.ifconfig`，`-a`/`-s`/`up`/`down` 选项，复杂可简化）
  - [ ] SubTask 4.12: `route`（用 `net.route-list`，`-n`/`-e`/`add`/`del` 选项）
  - [ ] SubTask 4.13: `netstat`（用 `net` 模块，`-a`/`-t`/`-u`/`-n`/`-l`/`-p` 选项）
  - [ ] SubTask 4.14: `ss`（Linux 读 `/proc/net/`，macOS 复用 netstat，`-t`/`-u`/`-l`/`-n`/`-p`）
  - [ ] SubTask 4.15: `arp`（用 `net.arp-list`，`-a`/`-n`/`-d` 选项）
  - [ ] SubTask 4.16: `domainname`/`dnsdomainname`/`nisdomainname`/`ypdomainname`（用 `os.getdomainname`）
  - [ ] SubTask 4.17: 可选 `pinky`（轻量 who，解析 `/var/run/utmp`，`-l`/`-w`/`-i` 选项，非 root 可读 utmp）

- [ ] Task 5: Batch 1 进程控制类命令
  - [ ] SubTask 5.1: `nice`（用 `os.setpriority`，`-n` 调整值/`--adjustment`）
  - [ ] SubTask 5.2: `renice`（用 `os.setpriority`，`-p`/`-g`/`-u` 指定 PID/GID/UID）
  - [ ] SubTask 5.3: `watch`（用 `process.spawn` + `os.sleep`，`-n` 间隔/`-d` 高亮/`-t` 无标题）
  - [ ] SubTask 5.4: `time`（用 `process.spawn` + 时间测量，`-p` POSIX 格式）
  - [ ] SubTask 5.5: `setsid`（用 `os.setsid`，`-w` 等待）
  - [ ] SubTask 5.6: `flock`（用 `os.flock`，`-s`/`-x`/`-u`/`-n`/`-w` 选项）
  - [ ] SubTask 5.7: `fuser`（Linux 读 `/proc/*/fd`，`-k`/`-m`/`-n` 选项）
  - [ ] SubTask 5.8: 可选 `chroot`（需 root，Linux）
  - [ ] SubTask 5.9: 可选 `chcon`/`runcon`（SELinux，Linux）
  - [ ] SubTask 5.10: 可选 `chrt`（实时调度，Linux）
  - [ ] SubTask 5.11: 可选 `taskset`（CPU 亲和性，Linux）

- [ ] Task 6: Batch 1 压缩/编码类命令
  - [ ] SubTask 6.1: `uuencode`/`uudecode`（纯 Nolang，`-m` base64 模式）
  - [ ] SubTask 6.2: `uuidgen`（用 `crypto/rand` 生成 v4，`-r`/`-t` 选项）
  - [ ] SubTask 6.3: `uuidparse`（纯 Nolang 解析，`-o` 输出格式）
  - [ ] SubTask 6.4: `cpio`（newc/old ASCII 格式，`-o`/`-i`/`-p` 模式，`-v`/`-H` 选项）
  - [ ] SubTask 6.5: `dos2unix`/`unix2dos`（CRLF ↔ LF，`-m`/`-n` 选项）
  - [ ] SubTask 6.6: `mac2unix`/`unix2mac`（CR ↔ LF）
  - [ ] SubTask 6.7: `shar`（shell 归档生成，纯 Nolang）
  - [ ] SubTask 6.8: `gzip`/`gunzip`/`zcat`/`gzexe`（用 `crypto/deflate`，`-c`/`-d`/`-k`/`-r`/`-1..-9` 选项）
  - [ ] SubTask 6.8b: `zforce`/`zgrep`/`zless`/`zmore`/`znew`/`uncompress`（gzip 包装器，解压后透传给对应命令 grep/less/more/compress，复用 gunzip，纯 Nolang）
  - [ ] SubTask 6.9: 可选 `bzip2`/`bunzip2`/`bzcat`（BWT，实现复杂）
  - [ ] SubTask 6.10: 可选 `xz`/`unxz`/`xzcat`/`lzma`/`unlzma`（LZMA，实现复杂）
  - [ ] SubTask 6.11: 可选 `lz4`/`unlz4`/`lzcat`（LZ4，相对简单）
  - [ ] SubTask 6.12: 可选 `zstd`/`unzstd`/`zstdcat`（Zstandard，实现复杂）
  - [ ] SubTask 6.13: 可选 `compress`/`uncompress`（LZW，相对简单）
  - [ ] SubTask 6.14: `iconv`（用 `iconv` 模块，`-f`/`-t`/`-l`/`-o` 选项）
  - [ ] SubTask 6.15: `recode`（同 iconv，`-l`/`-d` 选项）
  - [ ] SubTask 6.16: `convmv`（文件名字符集转换，纯 Nolang + fs.rename，`-r`/`--notest`）

- [ ] Task 7: Batch 1 文件查看类命令
  - [ ] SubTask 7.1: `less`/`more`（分页查看，需 termios，`-N`/`-S`/`+` 选项）
  - [ ] SubTask 7.2: `col`（过滤 reverse line feeds，`-b`/`-f`/`-l`/`-x` 选项）
  - [ ] SubTask 7.3: `colcrt`（模拟打印机列，`-`/`-2` 选项）
  - [ ] SubTask 7.4: `colrm`（按列删除，`start end`）
  - [ ] SubTask 7.5: `lam`（行拼接，`-s` 分隔符/`-p` 宽度）
  - [ ] SubTask 7.6: `ul`（下划线处理，`-t`/`-i` 选项）
  - [ ] SubTask 7.7: `look`（字典二分查找，`-d`/`-f`/`-t` 选项）
  - [ ] SubTask 7.8: 可选 `tput`（terminfo/termcap，`-T`/`-S` 选项）
  - [ ] SubTask 7.9: 可选 `stty`（termios，`-a`/`-g`/`-F` 选项，复杂）
  - [ ] SubTask 7.10: `reset`/`tset`（终端复位，输出 ESC 序列 `\033c` + stty sane，纯 Nolang，`-Q`/`-s`/`-I`/`-E` 选项）
  - [ ] SubTask 7.11: 可选 `tic`/`toe`（terminfo 编译/列举，需 terminfo 二进制解析，复杂）

- [ ] Task 8: Batch 1 网络类命令
  - [ ] SubTask 8.1: `wget`（已有 curl，新增 wget 语义，`-O`/`-q`/`-c`/`-r`/`-l` 选项）
  - [ ] SubTask 8.2: `nc`/`netcat`（用 net 模块，`-l`/`-p`/`-z`/`-v`/`-e` 选项）
  - [ ] SubTask 8.3: 可选 `socat`（高级网络中继，复杂）
  - [ ] SubTask 8.4: 可选 `rsync`（增量同步，复杂）
  - [ ] SubTask 8.5: 可选 `ssh`/`scp`/`sftp`/`ssh-keygen` 等（SSH 协议栈，成本极高）
  - [ ] SubTask 8.6: `telnet`（纯 Nolang + net，`-l`/`-p` 选项）
  - [ ] SubTask 8.7: `ftp`（纯 Nolang + net，`-i`/`-n`/`-v`/`-p` 选项）
  - [ ] SubTask 8.8: `tftp`（纯 Nolang + net，`-c`/`-g`/`-p` 选项）
  - [ ] SubTask 8.9: `host`/`dig`/`nslookup`（用 `dns` 模块扩展，`-t`/`-s`/`-v` 选项）
  - [ ] SubTask 8.10: 可选 `nsupdate`（动态 DNS 更新，复杂）
  - [ ] SubTask 8.11: `traceroute`（用原始套接字或 ICMP，`-n`/`-w`/`-q`/`-m` 选项）
  - [ ] SubTask 8.12: `tracepath`（同 traceroute，`-l`/`-m` 选项）
  - [ ] SubTask 8.13: `whois`（纯 Nolang + net，`-h`/`-p` 选项）
  - [ ] SubTask 8.14: 可选 `rcp`/`rsh`/`rlogin`（rcmd，已弃用）

- [ ] Task 9: Batch 1 其他类命令
  - [ ] SubTask 9.1: 可选 `bc`（任意精度计算器，用 bigint）
  - [ ] SubTask 9.2: 可选 `dc`（RPN 计算器）
  - [ ] SubTask 9.3: `locale`（查询区域设置，`-a`/`-m` 选项）
  - [ ] SubTask 9.4: 可选 `localedef`（生成区域数据库）
  - [ ] SubTask 9.5: 可选 `man`/`info`/`whatis`/`apropos`（手册系统，复杂）
  - [ ] SubTask 9.6: 可选 `crontab`/`at`/`batch`（定时任务，需守护进程）
  - [ ] SubTask 9.7: `mcookie`（128bit 随机数，用 crypto/rand）
  - [ ] SubTask 9.8: 可选 `uuidd`（UUID 守护进程）
  - [ ] SubTask 9.9: `logger`（用 `os.syslog`，`-t`/`-p`/`-i`/`-s` 选项）
  - [ ] SubTask 9.10: `gettext`/`ngettext`/`envsubst`（国际化，纯 Nolang，`-d`/`-e` 选项）
  - [ ] SubTask 9.11: `getopt`（参数解析，`-o`/`-l`/`--` 选项）
  - [ ] SubTask 9.12: `test`/`[`（条件测试，文件/字符串/整数测试，纯 Nolang）

- [ ] Task 10: 入口注册与文档
  - [ ] SubTask 10.1: `notools/main.no` 新增所有 Batch 1 命令的 `# /src/<cmd>.<cmd>-run` 导入与路由分支
  - [ ] SubTask 10.2: 更新 `print-usage` 帮助文本，按分组列出新增命令（Text/File/System/Process/Encoding/Viewing/Network/Misc）
  - [ ] SubTask 10.3: `no build notools/main.no` 成功产出完整二进制
  - [ ] SubTask 10.4: smoke test 抽验每类至少 2 个新命令（如 `b2sum`/`dd`/`md5sum`/`diff`/`cmp`/`xargs`/`which`/`link`/`rmdir`/`free`/`nice`/`gzip`/`zgrep`/`uuidgen`/`less`/`reset`/`nc`/`bc`/`mcookie`）
  - [ ] SubTask 10.5: `NOLANG_STDLIB_ISSUES.md` 顶部追加「〇·八、2026-07-28 notools Unix 工具集扩展（Git Bash 对比补齐）」段落
  - [ ] SubTask 10.6: 执行 `no vet`、`make lsp`、`go test` 确认无新增错误

# Task Dependencies

- Task 1 是 Task 2-9 部分子任务的依赖（提供底层 fs/os/process/net/crypto 函数）
  - Task 2: `b2sum` 依赖 1.7（blake2），`truncate` 依赖 1.1（fs.truncate）
  - Task 3: `link`/`rmdir`/`mknod`/`namei`/`sync`/`hardlink` 依赖 1.1/1.2
  - Task 4: `logname`/`hostid`/`sysctl`/`domainname` 依赖 1.3/1.4，`ifconfig`/`route`/`arp` 依赖 1.6
  - Task 5: `nice`/`renice`/`setsid`/`flock`/`watch`/`time` 依赖 1.3/1.4/1.5
  - Task 6: `gzip` 依赖 1.8，`iconv` 依赖 1.9
  - Task 8: 部分命令依赖 1.6（net 扩展）
- 纯 Nolang 命令（无依赖）可在 Task 1 之前并行实现：Task 2 的 `csplit`/`split`/`numfmt`/`dd`/`shred`/`md5sum`系列/`printf`，Task 2b 的 `diffengine`/`diff`/`cmp`/`sdiff`/`diff3`，Task 3 的 `unlink`/`install`/`dir`/`vdir`/`dircolors`/`pathchk`/`which`/`whereis`，Task 6 的 `uuencode`/`uudecode`/`uuidgen`/`uuidparse`/`cpio`/`dos2unix`/`unix2dos`/`mac2unix`/`unix2mac`/`shar`/`convmv`/`zforce`/`zgrep`/`zless`/`zmore`/`znew`/`uncompress`(依赖 gunzip)，Task 7 的 `col`/`colcrt`/`colrm`/`lam`/`ul`/`look`/`reset`/`tset`，Task 8 的 `telnet`/`ftp`/`tftp`/`whois`/`traceroute`，Task 9 的 `mcookie`/`logger`(部分)/`gettext`/`envsubst`/`getopt`/`test`
- 需 `process.spawn` 的命令依赖 Task 1.5：Task 2c 的 `xargs`，Task 2.12 的 `stdbuf`，Task 5 的 `watch`/`time`
- Task 10 依赖 Task 1-9 全部完成（汇总注册与 smoke test）
- 各 Task 内子任务可并行（不同命令文件相互独立）

# 平台兼容性要点

- Linux 特定命令（读 `/proc`/`/sys`）：`free`/`vmstat`/`pmap`/`lsof`/`lspci`/`lsusb`/`dmesg`/`fuser` 等，在 macOS 上输出 `unsupported on this platform` 并以退出码 1 退出
- macOS 特定命令（用 `sysctl`/`proc_pidinfo`）：在 Linux 上走等价 `/proc` 路径或输出 `unsupported`
- 需要 root 的命令（`mknod` 创建设备/`chroot`/`mkswap` 等）：非 root 时输出 `Operation not permitted` 并以退出码 1 退出
- 编译期平台隔离使用 Nolang 的 6 个平台注解：`#{linux-amd64}`/`#{linux-arm64}`/`#{mac-amd64}`/`#{mac-arm64}`/`#{win-amd64}`/`#{win-arm64}`，非匹配平台代码在编译时排除
