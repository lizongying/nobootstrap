# nobootstrap

Nolang（[lizongying/nolang](https://github.com/lizongying/nolang)）的一键脚手架。
一条 `curl | sh` 命令生成一个可直接开发的 Nolang 工作区：从 nolang 仓库拉取最新
`.agents`、生成 `AGENTS.md`、写入 `workspace.noml`、带上 GitHub Actions CI，并创建与项目同名的子包。
脚手架本身**不再内置 agents 快照**，每次生成都自动执行 `make sync-agents`，因此 skills/rules
始终跟上游一致；离线场景可用 `--agents-source=DIR` 或 `--no-sync-agents`。

## 一键使用

```sh
curl -fsSL https://lizongying.github.io/nobootstrap/install.sh | sh -s -- myapp
```

生成结果：

```
myapp/                      工作区根目录
├── AGENTS.md               AI agent 指南（按项目名生成）
├── Makefile                sync-agents / sync-links（生成时已自动从 nolang 拉取一次）
├── README.md
├── workspace.noml          myapp: './myapp'
├── .agents/                rules / skills（来自 nolang）+ plans / specs（本地）（权威来源）
│   ├── plans/
│   ├── rules/
│   ├── skills/
│   │   ├── nolang-app/
│   │   ├── nolang-compiler/
│   │   └── nolang-core/
│   └── specs/
├── .github/                CI（按项目名渲染）
│   ├── actions/setup-nolang/
│   └── workflows/
│       ├── test.yml        push / PR：编译、运行、测试，上传可执行文件 + ast.zip
│       └── release.yml     tag v*：多平台二进制 + ast.zip + checksums 发布
├── scripts/
│   └── sync-agents.sh      同步 .agents 到各工具目录
└── myapp/                  同名子项目
    ├── main.no
    ├── lib.no
    ├── package.noml
    ├── src/utils.no
    └── tests/test.no
```

生成的 `package.noml` 默认写 `compiler.version: 'latest'`，与 CI 里 `setup-nolang` 的默认版本一致。

然后：

```sh
cd myapp
no run myapp          # Hello, myapp
```

若还没有编译器：

```sh
curl -fsSL https://lizongying.github.io/nolang/install.sh | sh
```

或在生成时直接加 `--with-no` 让脚手架一并安装。

### 在已有目录里生成

```sh
mkdir myapp && cd myapp
curl -fsSL https://lizongying.github.io/nobootstrap/install.sh | sh -s -- --here
```

省略项目名时使用当前目录名。`--here` 表示不再套一层 `./myapp/`。

## 参数

| 参数 | 说明 |
| --- | --- |
| `NAME` | 项目名（字母 / 数字 / `_` / `-`），默认当前目录名 |
| `--here` | 在当前目录生成，而不是创建 `./NAME/` |
| `--force` | 目标非空时仍覆盖脚手架生成的文件（不删除其它文件） |
| `--with-no` | 同时运行官方 `no` 安装脚本 |
| `--no-verify` | 生成后不执行 `no run` 验证 |
| `--src=DIR` | 使用本地 nobootstrap 检出，跳过下载 |
| `--agents-source=DIR` | 用本地目录填充 `.agents`，跳过从 nolang 拉取（离线可用） |
| `--no-sync-agents` | 生成时不拉取 agents，仅保留空的 `.agents/` 骨架（完全离线） |

环境变量：`NO_BOOTSTRAP_SRC`、`NO_BOOTSTRAP_REPO`、`NO_BOOTSTRAP_BRANCH`、
`NO_LANG_REPO`（nolang git 地址）、`NO_LANG_BRANCH`（默认 `main`）、`NO_INSTALL_DIR`、
`NO_BIN`（用于本地验证的编译器路径）。
默认生成时会执行 `make sync-agents NO_LANG_REPO=... NO_LANG_BRANCH=...`；需要离线时加
`--agents-source=DIR` 或 `--no-sync-agents`（两者互斥时以 `--agents-source` 为准）。

## 生成的 CI

`.github/` 由 `templates/github/` 生成，工作流里的 `__PROJECT__` 会替换成实际项目名：

| 触发 | 工作流 | 行为 |
| --- | --- | --- |
| push / PR / 手动 | `test.yml` | 用本地 `setup-nolang` action 安装 `no`，编译并运行同名包，再跑 `no test <name>/tests`；把可执行文件与 `<name>-ast.zip` 上传为 CI 制品 |
| tag `v*` / 手动指定 tag | `release.yml` | 用 nolang 官方 `build-nolang` action 交叉编译 6 个目标并打包 `<name>-ast.zip`，上传 CI 制品、生成 checksums 并发布/更新 GitHub Release |

`release.yml` 的 `workflow_dispatch` 可传入已有 tag，用于补发资产（不会新建 Release）。

## `.agents` 同步

`.agents/` 是唯一权威来源。以下工具目录中的 `plans / rules / skills / specs`
都是指向它的相对软链接：

```
.cursor  .workbuddy  .workbuddy-ai  .catpaw  .trae  .trae-cn
.qoder   .mimocode   .deveco        .cline   .codex
```

同步分两层：**从上游 nolang 拉取内容** 与 **把内容映射到工具目录**。生成的项目自带
`Makefile`（由 `templates/Makefile` 渲染）：**bootstrap 在生成时已自动跑过一次 `make sync-agents`**，
之后随时可重跑拉取更新。直接可用：

```sh
make sync-agents                              # 拉取 nolang 的 .agents/skills + .agents/rules
make sync-agents NO_LANG_BRANCH=dev           # 指定分支 / tag
make sync-links                               # 刷新各工具目录软链接
```

`sync-agents` 参考 notools 的做法，但用 `git archive` 导出远端提交而非 `git checkout`，
因此不会触碰当前工作树；远端有的文件会覆盖，本地独有的 skills/rules 保留，`plans/` 与
`specs/` 完全不动。

手工修复或检查软链接：

```sh
sh scripts/sync-agents.sh
sh scripts/sync-agents.sh --check
```

脚本只创建/修复软链接；遇到同名真实文件或目录会跳过并提示，不会覆盖。
更新 `.agents/` 内容后重新运行即可。若某个工具需要独立配置，把软链接删掉换成真实目录，
之后再运行同步脚本会保留它。

## 本地开发

```sh
make test                             # 离线自检，无需网络/编译器
make test NO_BIN=/path/to/bin/no      # 额外验证生成的项目能编译运行
```

脚手架仓库本身不保存任何 agents 内容，也没有需要维护的快照。`bootstrap.sh` 在生成新项目时
自动调用新项目 `Makefile` 里的 `sync-agents`，用 `git archive` 从 nolang 拉取最新的
`skills/` 与 `rules/`（不触碰工作树）；`plans/` 与 `specs/` 保持本地独占。用法：

```sh
sh bootstrap.sh myapp                                   # 默认联网拉取最新 .agents
NO_LANG_BRANCH=dev sh bootstrap.sh myapp                 # 指定 nolang 分支
sh bootstrap.sh --agents-source=/path/to/agents myapp    # 离线：用本地目录填充
sh bootstrap.sh --no-sync-agents myapp                   # 离线：只建 .agents/ 骨架
```

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `install.sh` | `curl | sh` 入口：下载（或用本地检出）生成器并转交参数 |
| `bootstrap.sh` | 真正的生成器，可独立运行 |
| `templates/Makefile` | 生成到项目根目录的 `sync-agents` / `sync-links` 模板（bootstrap 生成时自动调用前者） |
| `templates/github/` | 内置 CI 模板：`setup-nolang` action、`test.yml`、`release.yml` |
| `scripts/sync-agents.sh` | 幂等地创建/检查工具目录软链接，同时被复制到生成的项目 |
| `scripts/selftest.sh` | 离线端到端自检（用临时 fixture 模拟 agents，不联网） |
