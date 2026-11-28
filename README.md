# nobootstrap

Nolang（[lizongying/nolang](https://github.com/lizongying/nolang)）的一键脚手架。
一条 `curl | sh` 命令生成一个可直接开发的 Nolang 工作区：同步 `.agents`、生成
`AGENTS.md`、写入 `workspace.noml`，并创建与项目同名的子包。

## 一键使用

```sh
curl -fsSL https://raw.githubusercontent.com/lizongying/nobootstrap/main/install.sh \
  | sh -s -- myapp
```

生成结果：

```
myapp/                      工作区根目录
├── AGENTS.md               AI agent 指南（按项目名生成）
├── README.md
├── workspace.noml          myapp: './myapp'
├── .agents/                rules / skills / plans / specs（权威来源）
│   ├── plans/
│   ├── rules/
│   ├── skills/
│   │   ├── nolang-app/
│   │   ├── nolang-compiler/
│   │   └── nolang-core/
│   └── specs/
├── scripts/
│   └── sync-agents.sh      同步 .agents 到各工具目录
└── myapp/                  同名子项目
    ├── main.no
    ├── lib.no
    ├── package.noml
    ├── src/utils.no
    └── tests/test.no
```

然后：

```sh
cd myapp
no run myapp          # Hello, myapp
```

若还没有编译器：

```sh
curl -fsSL https://raw.githubusercontent.com/lizongying/nolang/main/install.sh | sh
```

或在生成时直接加 `--with-no` 让脚手架一并安装。

### 在已有目录里生成

```sh
mkdir myapp && cd myapp
curl -fsSL https://raw.githubusercontent.com/lizongying/nobootstrap/main/install.sh \
  | sh -s -- --here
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
| `--agents-source=DIR` | 用指定目录替换内置的 `.agents` 内容 |

环境变量：`NO_BOOTSTRAP_SRC`、`NO_BOOTSTRAP_REPO`、`NO_BOOTSTRAP_BRANCH`、
`NO_INSTALL_DIR`、`NO_BIN`（用于本地验证的编译器路径）。

## `.agents` 同步

`.agents/` 是唯一权威来源。以下工具目录中的 `plans / rules / skills / specs`
都是指向它的相对软链接：

```
.cursor  .workbuddy  .workbuddy-ai  .catpaw  .trae  .trae-cn
.qoder   .mimocode   .deveco        .cline   .codex
```

手工修复或检查：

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
make update-agents NO_SRC=/path/to/nolang
```

`templates/agents/` 是从 nolang 仓库同步过来的 `.agents/` 快照。新增规则或 skill 后
用 `make update-agents` 刷新，再重新生成项目即可获得最新内容。

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `install.sh` | `curl | sh` 入口：下载（或用本地检出）生成器并转交参数 |
| `bootstrap.sh` | 真正的生成器，可独立运行 |
| `templates/agents/` | 内置的 `.agents` 快照 |
| `scripts/sync-agents.sh` | 幂等地创建/检查工具目录软链接，同时被复制到生成的项目 |
| `scripts/selftest.sh` | 离线端到端自检 |
