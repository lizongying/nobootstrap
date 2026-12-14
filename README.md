# nobootstrap

Nolang（[lizongying/nolang](https://github.com/lizongying/nolang)）的一键脚手架。
一条 `curl | sh` 命令生成一个可直接开发的 Nolang 工作区：从 nolang 仓库拉取最新
`.agents`、生成 `AGENTS.md`、带上 GitHub Actions CI，并创建与项目同名的子包。
脚手架本身**不再内置 agents 快照，也不内置包模板**：包骨架由编译器的 `no init` / `no new`
现场生成（自动填 git 作者信息、注册 workspace），skills/rules 每次生成都自动执行
`make sync-agents` 从上游拉取，因此两者始终最新。离线场景可用 `--agents-source=DIR`
或 `--no-sync-agents`，但**包生成仍需要可用的 `no`**（见下）。

## 一键使用

```sh
curl -fsSL https://lizongying.github.io/nobootstrap/install.sh | sh -s -- myapp
```

生成结果：

```
myapp/                      工作区根目录
├── AGENTS.md               AI agent 指南（按项目名生成）
├── Makefile                sync-agents / sync-links（生成时已自动从 nolang 拉取一次）
├── README.md               面向普通用户：安装与使用
├── CONTRIBUTING.md         面向开发者：构建、测试、提交约定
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
└── myapp/                  同名子项目（由 `no new myapp` 生成）
    ├── main.no
    ├── lib.no
    ├── package.noml
    ├── src/utils.no
    └── tests/test.no
```

`workspace.noml` 由 `no init` 创建、`myapp/` 整棵由 `no new myapp` 生成并自动注册；
`package.noml` 里的 `compiler.version` 默认为 `latest`，与 CI 的 `setup-nolang` 一致。

然后：

```sh
cd myapp
no run myapp          # Hello, Nolang!（`no new` 的默认入口）
```

**生成时需要可用的 `no` 编译器**（`no init` / `no new` 由它执行）。若还没有：

```sh
curl -fsSL https://lizongying.github.io/nolang/install.sh | sh
```

或生成时直接加 `--with-no` 让脚手架先安装再生成；也可用 `NO_BIN=/path/to/no` 指定。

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
| `--with-no` | 生成前先运行官方 `no` 安装脚本，再用它生成包 |
| `--no-verify` | 生成后不执行 `no run` 验证（包生成仍需 `no`） |
| `--src=DIR` | 使用本地 nobootstrap 检出，跳过下载 |
| `--agents-source=DIR` | 用本地目录填充 `.agents`，跳过从 nolang 拉取（离线可用） |
| `--no-sync-agents` | 生成时不拉取 agents，仅保留空的 `.agents/` 骨架 |

环境变量：`NO_BOOTSTRAP_SRC`、`NO_BOOTSTRAP_REPO`、`NO_BOOTSTRAP_BRANCH`、
`NO_LANG_REPO`（nolang git 地址）、`NO_LANG_BRANCH`（默认 `main`）、`NO_INSTALL_DIR`、
`NO_BIN`（`no` 二进制路径，同时用于包生成与验证）。
无 `no` 可用且未指定 `--with-no` / `NO_BIN` 时会直接报错；`--agents-source` /
`--no-sync-agents` 只影响 `.agents`，不影响包生成。默认生成时执行
`make sync-agents NO_LANG_REPO=... NO_LANG_BRANCH=...`（两者同时给出时以 `--agents-source` 为准）。

## 文档

- [CONTRIBUTING.md](CONTRIBUTING.md) —— 脚手架自身的工作方式、模板契约、自检、发布与提交约定
- 生成项目里的 `CONTRIBUTING.md` —— 面向该项目开发者的构建、测试与贡献指南
