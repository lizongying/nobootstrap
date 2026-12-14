# 为 nobootstrap 做贡献

本文面向 **开发者**：脚手架自身的工作方式、模板契约、自检、发布与提交约定。
只想生成项目、了解参数，请看 [README.md](README.md)。

## 本地开发

```sh
make test                             # 离线自检（临时 fixture 模拟 agents，不联网）
make test NO_BIN=/path/to/bin/no      # 指定用于生成包与验证的 no 二进制
sh bootstrap.sh --help                # 查看全部参数
```

`scripts/selftest.sh` 是端到端自检：在临时目录里生成项目、检查目录结构 / 占位符替换 /
软链接，随后清理。改动 `bootstrap.sh` 或 `templates/` 后先跑它。

脚手架仓库本身不保存任何 agents 内容，也没有需要维护的快照。`bootstrap.sh` 在生成新项目时
先 `no init` / `no new` 现场生成包骨架，再调用新项目 `Makefile` 里的 `sync-agents`，用
`git archive` 从 nolang 拉取最新的 `skills/` 与 `rules/`（不触碰工作树）；`plans/` 与
`specs/` 保持本地独占。用法：

```sh
sh bootstrap.sh myapp                                   # 默认联网拉取最新 .agents
NO_LANG_BRANCH=dev sh bootstrap.sh myapp                 # 指定 nolang 分支
sh bootstrap.sh --agents-source=/path/to/agents myapp    # 离线：用本地目录填充
sh bootstrap.sh --no-sync-agents myapp                   # 离线：只建 .agents/ 骨架
```

## 模板契约

生成结果由三部分组成，改任何一处都要同步检查其余两处：

1. `bootstrap.sh` 里直接 `cat >` 出的文件（`README.md`、`AGENTS.md`、`.gitignore`、`tmp/README.md`）。
2. `templates/` 下渲染的文件：`Makefile`、`CONTRIBUTING.md`、`LICENSE`、`github/`。
3. `no init` / `no new` 现场生成的包骨架（不要手写）。

**文档分工**：面向普通用户的安装、使用、参数写进生成的 `README.md`；面向开发者的目录结构、
构建、测试、Agent 配置、CI、提交约定写进 `templates/CONTRIBUTING.md`（`__PROJECT__` 占位符
会替换成项目名）。不要把开发者内容塞回 README。

**占位符**：模板里的 `__PROJECT__` 与 `LICENSE` 里的 `__YEAR__` 必须全部替换；
`bootstrap.sh` 在渲染后会检查残留并报错。

**忽略规则**：生成的 `.gitignore` 跟踪 `.agents/rules` 与 `.agents/skills`，只忽略
`.agents/plans/`、`.agents/specs/`、`tmp/` 与构建产物。

## 生成的 CI

`.github/` 由 `templates/github/` 生成，工作流里的 `__PROJECT__` 会替换成实际项目名：

| 触发 | 工作流 | 行为 |
| --- | --- | --- |
| push / PR / 手动 | `test.yml` | 用本地 `setup-nolang` action 安装 `no`，编译并运行同名包，再跑 `no test <name>/tests`；把可执行文件与 `<name>-ast.zip` 上传为 CI 制品 |
| tag `v*` / 手动指定 tag | `release.yml` | 用 nolang 官方 `build-nolang` action 交叉编译 6 个目标并打包 `<name>-ast.zip`，上传 CI 制品、生成 checksums 并发布/更新 GitHub Release |

`release.yml` 的 `workflow_dispatch` 可传入已有 tag，用于补发资产（不会新建 Release）。

## `.agents` 同步机制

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

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `install.sh` | `curl \| sh` 入口：下载（或用本地检出）生成器并转交参数 |
| `bootstrap.sh` | 真正的生成器，可独立运行 |
| `templates/Makefile` | 生成到项目根目录的 `sync-agents` / `sync-links` 模板（bootstrap 生成时自动调用前者） |
| `templates/CONTRIBUTING.md` | 生成到项目根目录的开发者指南模板：`__PROJECT__` 会替换为项目名；开发者向写这里，用户向写 `README.md` |
| `templates/LICENSE` | 生成到项目根目录的默认 MIT 许可模板：`__PROJECT__` / `__YEAR__` 会替换为项目名与当前年份 |
| `templates/github/` | 内置 CI 模板：`setup-nolang` action、`test.yml`、`release.yml` |
| `scripts/sync-agents.sh` | 幂等地创建/检查工具目录软链接，同时被复制到生成的项目 |
| `scripts/selftest.sh` | 离线端到端自检（临时 fixture 模拟 agents，不联网；需可用的 no 生成包） |

## 发布与提交约定

- 版本号在 `bootstrap.sh` 的 `BOOTSTRAP_VERSION`；改行为时同步更新并打 `vX.Y.Z` tag。
- 小步提交，提交信息用 `feat:` / `fix:` / `chore:` / `docs:` / `test:` 前缀，中文正文。
- 提交前跑 `make test`；模板改动要额外核对 `bootstrap.sh --help` 与实际生成结果是否一致。
- 不把构建产物、`tmp/`、密钥或本机路径写进提交。
- PR 描述写清楚：动机、生成结果的变化、验证方式（跑了哪些命令、结果如何）。

Feedback and contributions are always welcome! If you run into a bug or come up with an idea for
a new feature while using nobootstrap, feel free to open an issue or submit a pull request at
[lizongying/nolang](https://github.com/lizongying/nolang).