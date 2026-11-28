# 扩展 notools Unix 工具集 Spec

## Why

`notools` 当前已实现约 100 个 Unix 命令（详见 `notools/src/*.no`），覆盖 echo/cat/ls/grep/wc/md5/sha256/base64/curl/ping 等核心工具。但与 Windows Git Bash（MSYS2/MinGW `/usr/bin/`）提供的完整 Unix 工具集（约 350+ 命令）相比，仍缺少约 150 个常用命令。用户希望补齐这批缺失命令，使其达到「Git Bash 等效工具集」的覆盖度；对于 no 标准库尚不支持的底层能力，需要在 no 仓库侧补充标准库函数或内置 builtin。

本轮 spec 在 〇·一 版基础上，新增对 Git Bash 完整工具列表的逐项对比，按优先级与实现成本划分批次，明确每批命令的依赖与实现路径。

## What Changes

### notools 已有命令（baseline，约 100 个）

arch / awk / base32 / base64 / basename / cal / cat / chmod / chown / cksum / clear / column / comm / cp / curl / cut / date / df / dirname / du / echo / env / expand / expr / factor / false / file / find / fmt / fold / getconf / grep / groups / head / hexdump / hmac / hostname / id / join / kill / killall / ln / ls / md5 / md5x / mkdir / mkfifo / mktemp / mv / nl / nohup / nproc / od / paste / pgrep / pidof / ping / pkill / pr / printenv / ps / pwd / readlink / realpath / rename / rev / rm / sed / seq / sha1 / sha1x / sha224 / sha224x / sha256 / sha256x / sha384 / sha384x / sha512 / sha512x / shuf / sleep / sort / stat / sum / tac / tail / tar / tee / tempfile / timeout / top / touch / tr / tree / true / tsort / tty / uname / unexpand / uniq / unzip / uptime / wc / whoami / xxd / yes / zip

### Batch 1：高优先级核心工具补齐（本轮重点）

**A1. 文本/数据格式化类（纯 Nolang 即可实现）**
- `b2sum` — BLAKE2 哈希校验和（需在 `crypto/blake2` 新增 BLAKE2b/BLAKE2s 实现）
- `basenc` — 多格式编码（base32/base64/base64url/hex/z85，复用已有 base32/base64 + 新增 hex/z85）
- `csplit` — 按上下文（行号/正则）分割文件（纯 Nolang）
- `split` — 按大小/行数分割文件（纯 Nolang）
- `numfmt` — 数字格式化（千分位/IEC/SI 单位转换，纯 Nolang）
- `dd` — 字节级复制（`if`/`of`/`bs`/`count`/`skip`/`seek`，纯 Nolang + fs.read/write）
- `shred` — 安全擦除（多次随机覆盖后删除，纯 Nolang + crypto/rand + fs.write）
- `truncate` — 截断/扩展文件到指定大小（需 `fs.truncate`）
- `ptx` — 排列索引（纯 Nolang，可选）
- `md5sum` / `sha1sum` / `sha224sum` / `sha256sum` / `sha384sum` / `sha512sum` — coreutils `*sum` 命名别名（复用已有 md5/sha1/sha224/sha256/sha384/sha512，仅调整输出格式为 `<hash>  <file>` 与 `-c` 校验模式，纯 Nolang）
- `stdbuf` — 修改 stdio 缓冲模式运行命令（需 `process.spawn` + setvbuf，可选）
- `printf` — 格式化输出（shell builtin 语义，纯 Nolang；注意 Nolang 已废弃自身 `printf`，此命令实现 POSIX `printf(1)` 行为，不与语言内建冲突）

**A1b. 文本比较类（diffutils 等效，纯 Nolang 即可实现基础行级 diff）**
- `diff` — 逐行比较文件（实现 Myers diff 算法，`-u`/`-c`/`-r`/`-q`/`-y` 选项，纯 Nolang）
- `cmp` — 逐字节比较文件（`-l`/`-s` 选项，纯 Nolang）
- `sdiff` — 并排差异显示（`-w`/`-l`/`-o` 选项，复用 diff 引擎，纯 Nolang）
- `diff3` — 三路合并比较（纯 Nolang，可选）

**A1c. 参数构建类（findutils xargs）**
- `xargs` — 从 stdin 构建并执行命令（`-I`/`-n`/`-P`/`-0`/`-t`/`-r` 选项，需 `process.spawn`，纯 Nolang + process 模块）

**A2. 文件/路径类（部分需 no 新增标准库）**
- `link` — 创建硬链接（需 `fs.link`）
- `unlink` — 删除文件（封装已有 `fs.remove`）
- `install` — 安装文件（复制 + chmod + chown，纯 Nolang + fs.chmod）
- `rmdir` — 删空目录（需 `fs.rmdir` 或封装）
- `dir` / `vdir` — `ls` 变体（复用 ls 实现，调整默认输出格式）
- `dircolors` — 输出 LS_COLORS 配置（纯 Nolang）
- `mknod` — 创建特殊文件（需 `fs.mknod`，Linux 主，macOS 可选）
- `pathchk` — 路径名合法性检查（纯 Nolang）
- `namei` — 路径逐级解析显示（需 `fs.lstat` 逐级查询）
- `sync` — 同步文件系统缓冲（需 `fs.sync` 或 `sync(2)`）
- `hardlink` — 硬链接批量管理（需 `fs.link` + 目录遍历）
- `which` — 在 PATH 中查找命令（纯 Nolang + 环境变量 PATH 解析 + fs.stat）
- `whereis` — 查找命令的二进制/源码/手册路径（纯 Nolang + PATH + 标准目录扫描）
- `locate` — 从数据库查找文件名（纯 Nolang + 自维护简单数据库 `~/.notools/locatedb`，可选）
- `updatedb` — 更新 locate 数据库（遍历根目录写入 `~/.notools/locatedb`，可选，需 fs.walk）
- `realpath`（已在 Batch 0 实现，保留）
- `readlink`（已在 Batch 0 实现，保留）
- `mktemp`/`tempfile`（已在 Batch 0 实现，保留）
- `mkfifo`（已在 Batch 0 实现，保留）
- `rename`（已在 Batch 0 实现，保留）
- `file`（已在 Batch 0 实现，保留）
- `touch -d/-r`（已在 Batch 0 部分实现，需扩展 `fs.utime`）

**A3. 系统信息类（需 no 新增标准库）**
- `uname`（已在 Batch 0 实现，保留）
- `hostname`（已在 Batch 0 实现，保留）
- `id`（已在 Batch 0 实现，保留）
- `groups`（已在 Batch 0 实现，保留）
- `env`/`printenv`（已在 Batch 0 实现，保留）
- `arch`/`nproc`/`getconf`（已在 Batch 0 实现，保留）
- `tty`/`uptime`（已在 Batch 0 实现，保留）
- `logname` — 登录名（需 `os.getlogin` 或解析 `/var/run/utmp`，可选）
- `hostid` — 主机 ID（纯 Nolang，基于 hostname 哈希或 `gethostid(3)`）
- `free` — 内存使用（Linux 解析 `/proc/meminfo`，macOS 用 `sysctl hw.memsize` + `vm_stat`）
- `vmstat` — 虚拟内存统计（Linux 解析 `/proc/stat` + `/proc/meminfo`，macOS 用 `sysctl`）
- `pmap` — 进程内存映射（Linux 读 `/proc/<pid>/maps`，macOS 用 `proc_pidinfo`）
- `lsof` — 列出打开的文件（Linux 读 `/proc/<pid>/fd/*`，macOS 用 `proc_pidinfo`）
- `lspci` — PCI 设备列表（Linux 读 `/sys/bus/pci/devices/`）
- `lsusb` — USB 设备列表（Linux 读 `/sys/bus/usb/devices/`）
- `dmesg` — 内核日志（Linux 读 `/dev/kmsg` 或 syslog(2)，macOS 读 `/var/log/system.log`）
- `sysctl` — 内核参数读写（需 `os.sysctl` 新增；Linux 解析 `/proc/sys/`，macOS 用 `sysctl(3)`）
- `ifconfig` — 网络接口（需 `net.ifconfig` 或 ioctl SIOCGIFCONF，复杂）
- `route` — 路由表（Linux 读 `/proc/net/route`，macOS 用 `sysctl RTM_DUMP`）
- `netstat` — 网络状态（Linux 读 `/proc/net/tcp` 等，macOS 用 `sysctl net.inet`）
- `ss` — socket 统计（Linux 读 `/proc/net/sockstat`，macOS 用 `netstat(1)` 替代）
- `arp` — ARP 表（Linux 读 `/proc/net/arp`，macOS 用 `sysctl net.inet.arp`）
- `domainname` / `dnsdomainname` / `nisdomainname` / `ypdomainname` — 域名查询（需 `os.getdomainname`）
- `pinky` — 轻量 who（精简用户登录信息，需 utmp 解析，可选；非 root 可读 `/var/run/utmp`）

**A4. 进程控制类（需 no 新增标准库）**
- `kill`/`pkill`/`killall`/`pgrep`/`pidof`/`nohup`/`timeout`（已在 Batch 0 实现，保留）
- `nice` — 调整优先级执行（需 `os.setpriority` 或 `nice(3)`）
- `renice` — 重新调整优先级（同上）
- `watch` — 周期执行命令（需子进程 `process.spawn` + `os.sleep`）
- `time` — 计时执行命令（需子进程 + 时间测量）
- `setsid` — 新会话执行（需 `setsid(2)`）
- `flock` — 文件锁（需 `flock(2)`）
- `fuser` — 列出使用文件/套接字的进程（Linux 读 `/proc/*/fd`）
- `chroot` — 改变根目录执行（需 root，Linux 可选）
- `chcon`/`runcon` — SELinux 上下文（Linux 特定，可选）
- `chrt` — 实时调度策略（需 `sched_setscheduler`，Linux）
- `taskset` — CPU 亲和性（需 `sched_setaffinity`，Linux）

**A5. 压缩/编码类**
- `uudecode` / `uuencode` — UU 编码（纯 Nolang）
- `uuidgen` — UUID 生成（用 `crypto/rand` 生成 v4 UUID，纯 Nolang）
- `uuidparse` — UUID 解析（纯 Nolang）
- `cpio` — cpio 归档（newc/old ASCII 格式，纯 Nolang）
- `dos2unix` / `unix2dos` — 换行符 CRLF ↔ LF 转换（纯 Nolang）
- `mac2unix` / `unix2mac` — 换行符 CR ↔ LF 转换（纯 Nolang）
- `shar` — shell 归档生成（纯 Nolang）
- `gzip` / `gunzip` / `zcat` / `gzexe` — DEFLATE 算法（需 `crypto/deflate` 新增或 FFI zlib）
- `zforce` / `zgrep` / `zless` / `zmore` / `znew` / `uncompress` — gzip 包装器（解压后透传给 grep/less/more，复用 gunzip + 对应命令，纯 Nolang）
- `bzip2` / `bunzip2` / `bzcat` — BWT 算法（实现复杂，可选）
- `xz` / `unxz` / `xzcat` — LZMA 算法（实现复杂，可选）
- `lz4` / `unlz4` / `lzcat` — LZ4 算法（相对简单，可选）
- `lzma` / `unlzma` — 同 xz
- `zstd` / `unzstd` / `zstdcat` — Zstandard（实现复杂，可选）
- `compress` / `uncompress` — LZW 算法（相对简单，可选）
- `iconv` — 字符集转换（需 libiconv 或自实现常用编码 UTF-8/GBK/Shift_JIS）
- `recode` — 字符集转换（同 iconv）
- `convmv` — 文件名字符集转换（纯 Nolang + fs.rename）

**A6. 文件查看类**
- `less` / `more` — 分页查看（纯 Nolang + 终端 raw 模式，需 termios）
- `col` — 过滤 reverse line feeds（纯 Nolang）
- `colcrt` — 模拟打印机列处理（纯 Nolang）
- `colrm` — 按列删除（纯 Nolang）
- `lam` — 行拼接（纯 Nolang）
- `ul` — 下划线处理（纯 Nolang）
- `look` — 字典二分查找（纯 Nolang + `/usr/share/dict/words`）
- `tput` — 终端能力（需 terminfo/termcap，可选）
- `stty` — 终端设置（需 termios，复杂）
- `reset` / `tset` — 终端复位（输出 ESC 序列复位终端，纯 Nolang，`-Q`/`-s` 选项）
- `tic` / `toe` — terminfo 编译/列举（需 terminfo 解析，可选，复杂）

**A7. 网络类**
- `wget` — HTTP/HTTPS 下载（已有 curl，可扩展或新增 wget 语义）
- `nc` / `netcat` — 网络工具（已有 net 模块，封装即可）
- `socat` — 高级网络中继（实现复杂，可选）
- `rsync` — 增量同步（实现复杂，可选）
- `ssh`/`scp`/`sftp`/`ssh-keygen`/`ssh-add`/`ssh-agent`/`ssh-copy-id`/`ssh-keyscan` — SSH 协议栈（实现成本极高，可选）
- `telnet` — Telnet 客户端（纯 Nolang + net）
- `ftp` — FTP 客户端（纯 Nolang + net）
- `tftp` — TFTP 客户端（纯 Nolang + net）
- `host`/`dig`/`nslookup`/`nsupdate` — DNS 查询（需 `dns` 模块扩展支持任意记录类型）
- `traceroute` / `tracepath` — 路由追踪（需原始套接字或 ICMP）
- `whois` — WHOIS 查询（纯 Nolang + net）
- `rcp`/`rsh`/`rlogin` — rcmd 协议（已弃用，可选）

**A8. 其他类**
- `bc` / `dc` — 计算器（bc 任意精度，dc RPN；纯 Nolang + bigint）
- `dd`（同 A1）
- `locale` / `localedef` — 区域设置查询/生成（纯 Nolang + 环境变量）
- `man` / `info` / `whatis` / `apropos` — 手册页（需要 man 数据库解析，复杂）
- `crontab` / `at` / `batch` — 定时任务（需 crond/atd 配合，可选）
- `mcookie` — 128bit 随机数（纯 Nolang + crypto/rand）
- `uuidd` — UUID 守护进程（复杂，可选）
- `logger` — syslog 日志（需 `syslog(3)` 新增）
- `gettext` / `ngettext` / `envsubst` — 国际化（纯 Nolang）
- `getopt` — 参数解析（纯 Nolang）
- `test` / `[` — 条件测试（纯 Nolang + 文件/字符串/整数测试）

### Batch 2：可选扩展命令（后续轮次）

以下命令因实现成本高、平台依赖强或需求较低，列为可选：

- `bc`/`dc` 任意精度计算器（bigint 已有，但完整 bc 语义复杂）
- SSH 协议栈（`ssh`/`scp`/`sftp` 及配套）
- `bzip2`/`xz`/`zstd` 高压缩比算法
- `iconv`/`recode` 完整字符集转换（需 libiconv）
- `man`/`info` 手册系统
- `crontab`/`at` 定时任务
- `ifconfig`/`route`/`netstat`/`ss`/`ip` 完整网络配置（需大量 ioctl）
- `lspci`/`lsusb`/`dmesg`/`sysctl` 系统设备/日志（平台依赖强）
- `chroot`/`chcon`/`runcon`/`chrt`/`taskset`（需 root 或 Linux 特定）
- `agetty`/`init`/`halt`/`poweroff`/`reboot`/`shutdown`（系统控制，不在工具集范围）

### no 标准库新增/修改

为支撑上述命令，需在 `no` 仓库（`/Users/lizongying/IdeaProjects/no/src/std/`）补充：

1. **`fs.no` 新增**（Batch 1 必需）：
   - `fs.realpath(path) (abs str)` — 调用 `realpath(3)`（已实现）
   - `fs.readlink(link) (target str, ok bool)` — 调用 `readlink(2)`（已实现）
   - `fs.mkstemp(tmpl) (fd fd, name str)` — 调用 `mkstemp(3)`（已实现）
   - `fs.mkdtemp(tmpl) (name str, ok bool)` — 调用 `mkdtemp(3)`（已实现）
   - `fs.mkfifo(path, mode) (ok bool)` — 调用 `mkfifo(3)`（已实现）
   - `fs.utime(path, atime, mtime) (ok bool)` — 调用 `utime(2)`（已实现）
   - `fs.link(old, new) (ok bool)` — 调用 `link(2)`（新增）
   - `fs.rmdir(path) (ok bool)` — 调用 `rmdir(2)`（新增）
   - `fs.mknod(path, mode, dev) (ok bool)` — 调用 `mknod(2)`（新增，Linux 主）
   - `fs.truncate(path, len) (ok bool)` — 调用 `truncate(2)`（新增）
   - `fs.sync()` — 调用 `sync(2)`（新增）
   - `fs.lstat(path) (info FileInfo, ok bool)` — 调用 `lstat(2)`（已有 stat，需区分 lstat 不跟随符号链接）
2. **`os.no` 新增**（Batch 1 必需）：
   - `os.geteuid`/`os.getegid`（已实现）
   - `os.getgroups`（已实现）
   - `os.uname`（已实现）
   - `os.sysconf(name) (val i64)`（已实现）
   - `os.num-cpu`（已实现）
   - `os.signal(sig, handler)`（已实现）
   - `os.ttyname`（已实现）
   - `os.getlogin() (name str)` — 调用 `getlogin(3)`（新增）
   - `os.gethostid() (id i64)` — 调用 `gethostid(3)`（新增）
   - `os.setpriority(which, who, prio) (ok bool)` — 调用 `setpriority(2)`（新增）
   - `os.getpriority(which, who) (prio i64)` — 调用 `getpriority(2)`（新增）
   - `os.setsid() (pid i64)` — 调用 `setsid(2)`（新增）
   - `os.flock(fd, op) (ok bool)` — 调用 `flock(2)`（新增）
   - `os.sysctl(name) (val str, ok bool)` — 调用 `sysctl(2)`（新增，macOS/BSD）
   - `os.getdomainname() (name str)` — 调用 `getdomainname(2)`（新增）
3. **`process.no` 扩展**（Batch 1 必需）：
   - `process.list-all`（已实现）
   - `process.find-by-name(name) (pids []i64)`（已实现）
   - `process.spawn(path, argv) (pid i64)` — 调用 `fork`/`exec` 或 `posix_spawn`（新增，用于 watch/time/nohup/timeout）
   - `process.wait(pid) (status i64)` — 调用 `waitpid(2)`（新增）
4. **`net.no` 扩展**（Batch 1 部分）：
   - `net.ifconfig() (ifs []IfInfo)` — 网络接口列表（新增，ioctl SIOCGIFCONF）
   - `net.route-list() (routes []RouteInfo)` — 路由表（新增）
   - `net.arp-list() (arps []ArpInfo)` — ARP 表（新增）
5. **`crypto/blake2.no` 新增**：
   - `blake2b`/`blake2s` 哈希函数（支撑 `b2sum`）
6. **`crypto/deflate.no` 新增**（可选）：
   - DEFLATE 压缩/解压（支撑 gzip/gunzip/zcat）
7. **新增 `magic.no`**（位于 `std/fs` 或独立模块）：
   - 简化版 `fs.detect-type(path) (kind str)` — 基于扩展名 + 前 64 字节魔数判断（不依赖 libmagic，已实现）
8. **`logger`/`syslog` 新增**（可选）：
   - `os.syslog(priority, msg)` — 调用 `syslog(3)`（支撑 `logger` 命令）

### 不在本次范围

- 不重写已有约 100 个命令的实现
- 不实现需要 root 权限的命令（`mount`/`umount`/`mkfs`/`fdisk`/`init`/`shutdown`/`halt`/`poweroff`/`reboot`/`mkswap`/`swapon`/`swapoff`/`chroot`/`passwd`/`vipw`）
- 不实现完整 shell 作业控制（`jobs`/`bg`/`fg`/`wait`/`su`/`sudo`/`newgrp`）
- 不实现 `who`/`w`/`users`/`last`（需要 utmp/wtmp 解析，复杂且平台差异大）
- 不实现编辑器（`vi`/`vim`/`view`/`rvim`/`rview`/`nano`/`ed`/`ex`/`less`/`more` 中的编辑器部分）
- 不引入 libmagic/libiconv/libbz2/liblzma/libzstd 等外部 C 库依赖；压缩命令如需实现，采用纯 Nolang 或 FFI 可选
- 不变更 Nolang 语法规则
- 不实现开发工具链（`gcc`/`g++`/`cc`/`c++`/`make`/`cmake`/`ld`/`as`/`ar`/`nm`/`objcopy`/`objdump`/`readelf`/`strings`/`strip`/`size`/`addr2line`/`gdb`/`gprof`/`gcov`/`patch`/`rcs`/`cvs`/`svn`/`git`/`bison`/`yacc`/`flex`/`lex`/`m4`/`autoconf`/`automake`/`libtool`）；注意 `diff`/`cmp`/`sdiff`/`diff3`（diffutils 文本比较）属本轮实现范围，`patch`（补丁应用）不实现
- 不实现 shell 本身（`bash`/`dash`/`sh`/`ash`/`fc`）；注意 `test`/`[`/`getopt` 作为独立可执行命令（非 shell builtin 语义）属本轮实现范围

## Impact

- 受影响代码（no 仓库）：
  - `src/std/fs.no` — 新增 `link`/`rmdir`/`mknod`/`truncate`/`sync`/`lstat` 函数声明
  - `src/std/os.no` — 新增 `getlogin`/`gethostid`/`setpriority`/`getpriority`/`setsid`/`flock`/`sysctl`/`getdomainname`/`syslog`
  - `src/std/process.no` — 新增 `spawn`/`wait`
  - `src/std/net.no` — 新增 `ifconfig`/`route-list`/`arp-list`
  - `src/std/crypto/blake2.no` — 新增 BLAKE2b/BLAKE2s
  - `src/std/crypto/deflate.no` — 可选新增 DEFLATE
  - `src/build/llvm/call_stdlib.go` — 新增上述函数的 builtin 实现（CLibCall/ForwardFunc）
  - 可能新增 `src/std/syslog.no`、`src/std/iconv.no`
- 受影响代码（notools 仓库）：
  - `notools/main.no` — 注册新命令路由（新增约 60-80 个分支）
  - `notools/src/*.no` — 新增 60-80 个命令实现文件，含：
    - 文本比较：`diff.no`/`cmp.no`/`sdiff.no`/`diff3.no`（共享 Myers diff 引擎 `diffengine.no`）
    - 参数构建：`xargs.no`
    - 命令查找：`which.no`/`whereis.no`/`locate.no`/`updatedb.no`
    - coreutils `*sum` 别名：`md5sum.no`/`sha1sum.no`/`sha224sum.no`/`sha256sum.no`/`sha384sum.no`/`sha512sum.no`（复用现有哈希实现 + `-c` 校验模式）
    - gzip 包装器：`zforce.no`/`zgrep.no`/`zless.no`/`zmore.no`/`znew.no`/`uncompress.no`
    - 终端复位：`reset.no`/`tset.no`
    - `printf.no`/`stdbuf.no`/`pinky.no` 等
  - `notools/NOLANG_STDLIB_ISSUES.md` — 追加本轮新增能力记录
- 受影响既有 spec：与 `verify-fix-nolang-stdlib-issues` 有交集（仍依赖 B1/B19 修复后的 codegen 稳定性），独立推进

## ADDED Requirements

### Requirement: 补齐 Git Bash 等效 Unix 命令集

系统 SHALL 在 `notools` 中新增 Windows Git Bash 提供但 notools 当前缺失的常用 Unix 命令，使其覆盖度接近 Git Bash 默认工具集。本轮（Batch 1）聚焦高优先级核心工具，按类别分批实现。

#### Scenario: 文本处理命令可用
- **WHEN** 执行 `notools basename /a/b/c.txt`、`notools dirname /a/b/c.txt`、`notools seq 1 5`、`notools tac file`、`notools rev file`、`notools nl file`、`notools yes 'hi'`（中断）、`notools true`、`notools false`、`notools b2sum file`、`notools basenc --base64 file`、`notools csplit file 10`、`notools split -l 100 file`、`notools numfmt --to=si 1000`、`notools dd if=in of=out bs=1k count=1`、`notools shred file`、`notools truncate -s 1M file`、`notools md5sum file`、`notools sha256sum file`、`notools md5sum -c checksum.txt`、`notools printf '%d %s\n' 42 hi`、`notools stdbuf -o0 cmd`
- **THEN** 各命令行为与 POSIX/GNU Coreutils 等效命令一致；`md5sum`/`sha256sum` 等输出 `<hash>  <file>` 格式，`-c` 校验模式输出 `<file>: OK`

#### Scenario: 文本比较命令可用（diffutils 等效）
- **WHEN** 执行 `notools diff a b`、`notools diff -u a b`、`notools diff -y a b`、`notools cmp a b`、`notools cmp -l a b`、`notools sdiff a b`、`notools diff3 mine older yours`
- **THEN** diff/cmp/sdiff/diff3 行为与 GNU diffutils 等效命令一致（diff 输出 `<`/`>`/`---`/`+++` 行，cmp 字节级差异定位，sdiff 并排 `|`/`<`/`>` 标记，diff3 三路合并冲突标记）

#### Scenario: 参数构建命令可用
- **WHEN** 执行 `notools find . -name '*.txt' | notools xargs grep foo`、`notools xargs -n 1 -I {} echo {}`、`notools xargs -0 -P 4 cmd`、`notools xargs -t -r cmd`
- **THEN** xargs 从 stdin 读取参数，按 `-n`/`-I`/`-0`/`-P`/`-t`/`-r` 选项构建并执行命令

#### Scenario: 文件路径命令可用
- **WHEN** 执行 `notools realpath ./x`、`notools readlink l`、`notools mktemp`、`notools mkfifo p`、`notools file f`、`notools link a b`、`notools unlink f`、`notools install -m 755 src dst`、`notools rmdir emptydir`、`notools dir`、`notools vdir`、`notools dircolors`、`notools pathchk /a/b`、`notools namei /a/b/c`、`notools sync`、`notools mknod p p 1 2`（Linux）、`notools which ls`、`notools whereis ls`、`notools locate foo.txt`、`notools updatedb`
- **THEN** 各命令输出符合预期（realpath 输出绝对路径，readlink 输出链接目标，mktemp 创建并输出临时文件名，mkfifo 创建 FIFO，file 输出类型描述，link 创建硬链接，unlink 删除文件，install 安装文件并设权限，rmdir 删空目录，dir/vdir 列出目录，dircolors 输出 LS_COLORS，pathchk 检查路径合法性，namei 逐级解析路径，sync 同步缓冲，which 输出 PATH 中首个匹配，whereis 输出二进制/手册路径，locate 查询本地数据库）

#### Scenario: 系统信息命令可用
- **WHEN** 执行 `notools uname -a`、`notools hostname`、`notools id`、`notools groups`、`notools env`、`notools printenv PATH`、`notools arch`、`notools nproc`、`notools uptime`、`notools logname`、`notools hostid`、`notools free`、`notools vmstat`、`notools pmap <pid>`、`notools lsof`、`notools lspci`、`notools lsusb`、`notools dmesg`、`notools sysctl kernel.osrelease`、`notools ifconfig`、`notools route`、`notools netstat`、`notools ss`、`notools arp`、`notools domainname`
- **THEN** 输出与系统对应字段一致（在支持该命令的平台上）

#### Scenario: 进程控制命令可用
- **WHEN** 执行 `notools kill <pid>`、`notools pkill <name>`、`notools pgrep <name>`、`notools pidof <name>`、`notools nohup cmd...`、`notools timeout 3 cmd...`、`notools nice -n 5 cmd...`、`notools renice +5 -p <pid>`、`notools watch -n 1 date`、`notools time ls`、`notools setsid cmd...`、`notools flock /tmp/lock cmd...`、`notools fuser -k /tmp/file`
- **THEN** 行为与 POSIX/GNU 等效命令一致

#### Scenario: 压缩编码命令可用
- **WHEN** 执行 `notools uuencode in out`、`notools uudecode out`、`notools uuidgen`、`notools uuidparse <uuid>`、`notools cpio -o < files`、`notools dos2unix file`、`notools unix2dos file`、`notools mac2unix file`、`notools shar files`、`notools gzip file`、`notools gunzip file.gz`、`notools zcat file.gz`、`notools zgrep pattern file.gz`、`notools zless file.gz`、`notools zmore file.gz`、`notools zforce file.gz`、`notools znew file.Z`、`notools uncompress file.Z`、`notools bzip2 file`、`notools xz file`、`notools lz4 file`、`notools zstd file`、`notools iconv -f UTF-8 -t GBK file`、`notools recode UTF-8..GBK file`
- **THEN** 输出格式与 GNU/Coreutils 等效命令兼容；gzip 包装器（zgrep/zless/zmore/zforce/znew/uncompress）解压后透传给对应命令

#### Scenario: 文件查看命令可用
- **WHEN** 执行 `notools less file`、`notools more file`、`notools col`、`notools colcrt file`、`notools colrm 1 10`、`notools lam f1 f2`、`notools ul file`、`notools look word`、`notools tput clear`、`notools stty -a`、`notools reset`、`notools tset`
- **THEN** 行为与 POSIX/GNU 等效命令一致；reset/tset 输出终端复位 ESC 序列

#### Scenario: 网络命令可用
- **WHEN** 执行 `notools wget http://example.com/`、`notools nc host 80`、`notools telnet host`、`notools ftp host`、`notools tftp host`、`notools host example.com`、`notools dig example.com`、`notools nslookup example.com`、`notools traceroute example.com`、`notools tracepath example.com`、`notools whois example.com`
- **THEN** 行为与等效网络工具一致

#### Scenario: 其他命令可用
- **WHEN** 执行 `notools bc '1+2'`、`notools dc '1 2 + p'`、`notools dd if=/dev/zero of=x bs=1k count=1`、`notools locale`、`notools man ls`、`notools apropos keyword`、`notools whatis ls`、`notools mcookie`、`notools logger -t tag msg`、`notools gettext msgid`、`notools envsubst < template`、`notools getopt opt args...`、`notools test -f file`、`notools [ -f file ]`
- **THEN** 行为与等效命令一致

### Requirement: no 标准库补充底层能力

系统（no 编译器/标准库） SHALL 补充支撑上述命令所需的底层函数。

#### Scenario: fs 新增函数
- **WHEN** 调用 `fs.realpath('./a/b')`、`fs.readlink('l')`、`fs.mkstemp('tmpXXXXXX')`、`fs.mkdtemp('dXXXXXX')`、`fs.mkfifo('p', 0o644)`、`fs.utime('f', 0, 0)`、`fs.link('a', 'b')`、`fs.rmdir('d')`、`fs.mknod('p', 0o644, 0)`、`fs.truncate('f', 1024)`、`fs.sync()`、`fs.lstat('l')`
- **THEN** 返回值符合 POSIX 语义，错误时返回安全零值（false/空串）

#### Scenario: os 新增函数
- **WHEN** 调用 `os.geteuid()`、`os.getegid()`、`os.getgroups()`、`os.uname()`、`os.sysconf(name)`、`os.num-cpu()`、`os.signal(sig, handler)`、`os.ttyname()`、`os.getlogin()`、`os.gethostid()`、`os.setpriority(0, 0, 5)`、`os.getpriority(0, 0)`、`os.setsid()`、`os.flock(fd, 2)`、`os.sysctl('kern.osrelease')`、`os.getdomainname()`、`os.syslog(6, 'msg')`
- **THEN** 返回值与系统调用一致

#### Scenario: process 新增函数
- **WHEN** 调用 `process.list-all()`、`process.find-by-name('sh')`、`process.spawn('/bin/ls', ['-la'])`、`process.wait(pid)`
- **THEN** 返回当前进程列表/匹配 PID 列表/子进程 PID/退出状态

#### Scenario: net 新增函数
- **WHEN** 调用 `net.ifconfig()`、`net.route-list()`、`net.arp-list()`
- **THEN** 返回当前网络接口/路由/ARP 表信息

#### Scenario: crypto 新增模块
- **WHEN** 调用 `blake2b(data)`、`blake2s(data)`、`deflate.compress(data)`、`deflate.decompress(data)`
- **THEN** 返回正确的 BLAKE2 哈希值或 DEFLATE 压缩/解压结果

### Requirement: notools 入口注册与文档更新

系统 SHALL 在 `notools/main.no` 注册所有新增命令路由，并更新 `print-usage` 帮助；在 `NOLANG_STDLIB_ISSUES.md` 追加本轮新增能力记录。

#### Scenario: 命令路由
- **WHEN** 执行 `notools <new-cmd> [args]`
- **THEN** 正确分发到对应实现，未知命令仍走 `Unknown command` 路径

#### Scenario: 帮助文本分组
- **WHEN** 执行 `notools`（无参数）或 `notools --help`
- **THEN** `print-usage` 按分组列出所有命令：Text processing / File & path / System info / Process control / Compression & encoding / File viewing / Network / Misc

#### Scenario: 文档更新
- **WHEN** 本轮工作完成
- **THEN** `NOLANG_STDLIB_ISSUES.md` 顶部新增「〇·八、2026-07-28 notools Unix 工具集扩展（Git Bash 对比补齐）」段落，列出新增命令清单与依赖的标准库函数，附 Git Bash 工具列表对比表

## MODIFIED Requirements

### Requirement: notools Unix 工具集覆盖度

notools SHALL 维持与 Git Bash 默认工具集的命令覆盖度等效。每轮扩展后，在 `NOLANG_STDLIB_ISSUES.md` 追加段落记录新增命令与依赖，历史段落保留。Batch 1 完成后，notools 命令数应从约 100 增至 170+（含本轮新增的 diffutils/findutils/`*sum` 别名/gzip 包装器/终端复位等）；Batch 2 可选扩展完成后达到 200+。

### Requirement: 平台兼容性

notools SHALL 在 macOS 与 Linux 上保持命令行为一致。对于平台特定命令（如 `ifconfig`/`route`/`netstat` 读 `/proc` 的实现），在 macOS 上通过 `sysctl` 或其他等价路径实现；对于仅在 Linux 可用的命令（如 `mknod` 创建设备节点需 root），在 macOS 上输出 `unsupported on this platform` 并以退出码 1 退出，不崩溃。

#### Scenario: 平台特定命令优雅降级
- **WHEN** 在 macOS 上执行 `notools mknod` 等仅 Linux 支持的命令
- **THEN** 输出 `unsupported on this platform` 到 stderr，退出码 1，不 panic

## Git Bash 工具列表对比参考

notools 已有 vs Git Bash 提供（按字母序，仅列差异项）：

- **已有**：arch / awk / base32 / base64 / basename / cal / cat / chmod / chown / cksum / clear / column / comm / cp / curl / cut / date / df / dirname / du / echo / env / expand / expr / factor / false / file / find / fmt / fold / getconf / grep / groups / head / hexdump / hmac / hostname / id / join / kill / killall / ln / ls / md5 / mkdir / mkfifo / mktemp / mv / nl / nohup / nproc / od / paste / pgrep / pidof / ping / pkill / pr / printenv / ps / pwd / readlink / realpath / rename / rev / rm / sed / seq / sha1 / sha224 / sha256 / sha384 / sha512 / shuf / sleep / sort / stat / sum / tac / tail / tar / tee / tempfile / timeout / top / touch / tr / tree / true / tsort / tty / uname / unexpand / uniq / unzip / uptime / wc / whoami / xxd / yes / zip

- **Git Bash 有 notools 缺（Batch 1 目标）**：b2sum / basenc / bc / cmp / csplit / dd / diff / diff3 / dircolors / dir / dos2unix / flock / free / fuser / gettext / getopt / gunzip / gzexe / gzip / hardlink / host / hostid / iconv / install / lam / link / locale / locate / logger / logname / look / lspci / lsusb / lz4 / lzcat / lzma / md5sum / mcookie / mknod / more / namei / nc / netcat / netstat / nice / nslookup / numfmt / pathchk / pinky / pmap / printf / recode / renice / reset / rmdir / rsync / sdiff / setsid / shred / sha1sum / sha224sum / sha256sum / sha384sum / sha512sum / split / ss / stdbuf / stty / sync / sysctl / test / time / traceroute / truncate / ul / unix2dos / unlink / updatedb / uuencode / uudecode / uuidgen / uuidparse / vmstat / watch / wget / whereis / which / whois / xargs / xz / xzcat / zcat / zforce / zgrep / zless / zmore / znew / uncompress / zstd / [

- **Git Bash 有 notools 缺（Batch 2 可选）**：arp / at / batch / bison / bzip2 / bzcat / chcon / chroot / chrt / col / colcrt / colrm / column(已有) / convmv / cpio / crontab / cvs / dc / dig / domainname / dmesg / ed / envsubst / ex / flex / ftp / gawk / gdb / info / ip / lex / m4 / make / man / nano / nisdomainname / nohup(已有) / nsupdate / patch / rcp / rlogin / rlog / rsh / runcon / shar / sftp / sh / socat / ssh / ssh-add / ssh-agent / ssh-keygen / ssh-keyscan / svn / tac(已有) / talk / taskset / telnet / tftp / tic / toe / tput / tracepath / tset / unshare / unlz4 / unlzma / unxz / unzstd / uuidd / view / vim / whatis / who / w / yacc / ypdomainname / zstdcat / compress
