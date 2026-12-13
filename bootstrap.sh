#!/bin/sh
# nobootstrap — generate a Nolang workspace project in one step.
#
# Usage:
#   sh bootstrap.sh myapp                 # create ./myapp/ workspace (default)
#   sh bootstrap.sh --here myapp          # scaffold the current directory
#   sh bootstrap.sh --with-no myapp       # also install the `no` compiler
#
# Environment:
#   NO_BOOTSTRAP_SRC      local checkout of nobootstrap (skips download)
#   NO_BOOTSTRAP_REPO     GitHub repo, default lizongying/nobootstrap
#   NO_BOOTSTRAP_BRANCH   branch/tag, default main
#   NO_LANG_REPO          nolang git remote for agents (default github.com/lizongying/nolang.git)
#   NO_LANG_BRANCH        nolang branch/tag for agents (default main)
#   NO_BIN                path to a `no` binary (used for scaffolding and verification)

set -eu

BOOTSTRAP_VERSION='0.1.0'
REPO="${NO_BOOTSTRAP_REPO:-lizongying/nobootstrap}"
BRANCH="${NO_BOOTSTRAP_BRANCH:-main}"
NOLANG_REPO='lizongying/nolang'
NO_INSTALL_URL="https://raw.githubusercontent.com/${NOLANG_REPO}/main/install.sh"
# Upstream used by the generated project's `make sync-agents` to refresh .agents/.
NO_LANG_REPO="${NO_LANG_REPO:-https://github.com/lizongying/nolang.git}"
NO_LANG_BRANCH="${NO_LANG_BRANCH:-main}"

HERE=0
FORCE=0
WITH_NO=0
VERIFY=1
SYNC_AGENTS=1
PROJECT_NAME=''
SRC_DIR="${NO_BOOTSTRAP_SRC:-}"
TMP_ROOT=''
NO="${NO_BIN:-}"

say() { printf '%s\n' "$*"; }
die() { printf 'bootstrap: %s\n' "$*" >&2; exit 1; }
cleanup() { [ -n "$TMP_ROOT" ] && [ -d "$TMP_ROOT" ] && rm -rf "$TMP_ROOT"; return 0; }
trap cleanup EXIT HUP INT TERM

usage() {
    cat <<'EOF'
nobootstrap — Nolang workspace generator

Usage:
  sh bootstrap.sh [OPTIONS] [NAME]

  NAME                 project name (letters, digits, '_' and '-' only)
                       default: basename of the current directory

Options:
  --here               scaffold the current directory instead of ./NAME/
  --force              overwrite generated files in a non-empty directory
  --with-no            install/refresh the `no` compiler via the official installer
  --no-verify          do not run `no run` on the generated project
                       (note: a `no` binary is still required to scaffold the package)
  --src=DIR            use a local nobootstrap checkout (no download)
  --agents-source=DIR  populate .agents from DIR instead of fetching nolang
  --no-sync-agents     skip the automatic `make sync-agents` (offline scaffold)
  -h, --help           show this help
  -V, --version        show version

Result (NAME=myapp):
  myapp/                 workspace root
  ├── AGENTS.md          agent guide for this workspace
  ├── Makefile           sync-agents / sync-links utilities
  ├── workspace.noml     registers `myapp: './myapp'`
  ├── .agents/           canonical rules / skills (from nolang) + local plans / specs
  ├── .cursor/ ...       symlinks back into .agents/ (same for other tools)
  ├── .github/           setup-nolang action + test / release workflows
  ├── README.md
  └── myapp/             same-named package
      ├── main.no
      ├── lib.no
      ├── package.noml
      ├── src/utils.no
      └── tests/test.no
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        -V|--version) say "$BOOTSTRAP_VERSION"; exit 0 ;;
        --here) HERE=1; shift ;;
        --force) FORCE=1; shift ;;
        --with-no) WITH_NO=1; shift ;;
        --no-verify) VERIFY=0; shift ;;
        --no-sync-agents) SYNC_AGENTS=0; shift ;;
        --src) [ "$#" -ge 2 ] || die '--src needs a directory'; SRC_DIR="$2"; shift 2 ;;
        --src=*) SRC_DIR="${1#*=}"; shift ;;
        --agents-source) [ "$#" -ge 2 ] || die '--agents-source needs a directory'; AGENTS_SOURCE="$2"; shift 2 ;;
        --agents-source=*) AGENTS_SOURCE="${1#*=}"; shift ;;
        --) shift; break ;;
        -*) die "unknown option: $1" ;;
        *) [ -z "$PROJECT_NAME" ] || die "too many arguments: $1"; PROJECT_NAME="$1"; shift ;;
    esac
done

# ── locate source tree (templates live next to bootstrap.sh) ───────────────
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -z "$SRC_DIR" ] && [ -d "$SCRIPT_DIR/templates/github" ]; then
    SRC_DIR="$SCRIPT_DIR"
fi
if [ -z "$SRC_DIR" ]; then
    command -v curl >/dev/null 2>&1 || die 'curl is required to download nobootstrap'
    command -v tar >/dev/null 2>&1 || die 'tar is required to unpack nobootstrap'
    TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/nobootstrap.XXXXXX") || die 'cannot create temp dir'
    ARCHIVE="$TMP_ROOT/src.tar.gz"
    say "→ downloading nobootstrap (${REPO}@${BRANCH})"
    curl -fsSL --retry 3 --connect-timeout 20 --max-time 3600 \
        -o "$ARCHIVE" "https://github.com/${REPO}/archive/refs/heads/${BRANCH}.tar.gz" \
        || die "cannot download ${REPO}"
    tar -xzf "$ARCHIVE" -C "$TMP_ROOT" || die 'cannot unpack nobootstrap'
    SRC_DIR=$(find "$TMP_ROOT" -mindepth 1 -maxdepth 1 -type d -name 'nobootstrap-*' | head -n 1)
    [ -n "$SRC_DIR" ] || die 'archive does not contain a nobootstrap directory'
fi
[ -f "$SRC_DIR/bootstrap.sh" ] || die "not a nobootstrap checkout: $SRC_DIR"
[ -d "$SRC_DIR/templates/github" ] || die "missing templates/github in $SRC_DIR"
[ -f "$SRC_DIR/scripts/sync-agents.sh" ] || die "missing scripts/sync-agents.sh in $SRC_DIR"
[ -f "$SRC_DIR/templates/Makefile" ] || die "missing templates/Makefile in $SRC_DIR"

# ── project name / target directory ────────────────────────────────────────
if [ -z "$PROJECT_NAME" ]; then
    PROJECT_NAME=$(basename "$PWD")
fi
case "$PROJECT_NAME" in
    ''|*[!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-]*)
        die "invalid project name '$PROJECT_NAME' (use letters, digits, '_' or '-')" ;;
esac
case "$PROJECT_NAME" in
    -*) die "project name cannot start with '-'" ;;
esac

if [ "$HERE" -eq 1 ]; then
    ROOT="$PWD"
else
    ROOT="$PWD/$PROJECT_NAME"
fi

if [ -e "$ROOT" ]; then
    # An empty target directory is fine; a populated one needs --force.
    if [ -d "$ROOT" ]; then
        NONEMPTY=$(find "$ROOT" -mindepth 1 -maxdepth 1 -print 2>/dev/null | head -n 1)
        if [ -n "$NONEMPTY" ] && [ "$FORCE" -ne 1 ]; then
            die "$ROOT is not empty (use --force to scaffold anyway)"
        fi
    else
        die "$ROOT exists and is not a directory"
    fi
fi

say "→ workspace: $ROOT"
mkdir -p "$ROOT"

# ── .agents (canonical source) ─────────────────────────────────────────────
# Content is not vendored here. It is populated either from --agents-source=DIR
# or by running the generated Makefile's `sync-agents` against the nolang repo
# (see the block after scripts/ are in place). Always create the four subdirs:
# sync-agents.sh links all of them, and plans/specs stay local-only.
AGENTS_DIR="$ROOT/.agents"
mkdir -p "$AGENTS_DIR/plans" "$AGENTS_DIR/rules" "$AGENTS_DIR/skills" "$AGENTS_DIR/specs"

# ── workspace docs ─────────────────────────────────────────────────────────
cat > "$ROOT/AGENTS.md" <<EOF
# Agent 指南 — ${PROJECT_NAME}

本文件面向 AI 编码代理：说明本工作区的结构与约定。动手前先按下面的路由读取
\`.agents/skills/\` 中对应 skill，再开始写代码。

> 本工作区由 [nobootstrap](https://github.com/lizongying/nobootstrap) 生成。
> \`.agents/\` 是唯一权威来源；其余工具目录通过软链接指向它，不要直接修改链接里的内容。

## 1. 目录结构

| 路径 | 职责 |
| --- | --- |
| \`workspace.noml\` | 工作区根定义，登记各包路径 |
| \`Makefile\` | \`make sync-agents\` 从 nolang 拉取 skills/rules；\`make sync-links\` 刷新软链接 |
| \`${PROJECT_NAME}/\` | 同名 Nolang 包，由 \`no new ${PROJECT_NAME}\` 生成：\`main.no\` / \`lib.no\` / \`src/\` / \`tests/\` |
| \`.agents/rules/\` | 项目红线与通用规则 |
| \`.agents/skills/\` | 语言 / 编译器深度知识（按需加载） |
| \`.agents/plans/\` \`.agents/specs/\` | AI 实施计划与需求 / 技术规格落盘 |
| \`scripts/sync-agents.sh\` | 把 \`.agents/\` 同步到各工具目录（幂等） |
| \`.github/workflows/\` | CI：push / PR 自检（上传可执行文件 + ast.zip），tag \`v*\` 发布多平台二进制 + ast.zip |

## 2. 常用命令

\`\`\`sh
no run ${PROJECT_NAME}              # 构建并运行同名包
no build ${PROJECT_NAME}            # 只构建
no test ${PROJECT_NAME}/tests       # 运行测试
no fmt -w ${PROJECT_NAME}           # 格式化 .no / .noml
make sync-agents                    # 从 nolang 拉取 skills/rules 到 .agents/
make sync-links                     # 重新同步 .agents 软链接
sh scripts/sync-agents.sh           # 同上（直接调用脚本）
git tag v0.1.0 && git push origin v0.1.0  # 触发 Release CI
\`\`\`

未安装编译器时：\`curl -fsSL https://raw.githubusercontent.com/${NOLANG_REPO}/main/install.sh | sh\`

## 3. Agent Skills 路由

| skill | 何时用 |
| --- | --- |
| \`nolang-app\` | 写 / 改 \`${PROJECT_NAME}/**/*.no\` 业务代码、std API、包 / workspace、FFI、并发 |
| \`nolang-core\` | 语言语义 / 语法 / std 签名查询，以及代码评审；由角色 skill 依赖 |
| \`nolang-compiler\` | 仅当本工作区同时维护 \`no\` 编译器源码（\`src/**/*.go\`）时加载 |

优先级：实测 > \`AGENTS.md\` > \`.agents/rules/\` > 角色 skill > \`nolang-core\`。
单次加载正文上限 1200 行：先看 \`SKILL.md\` 路由，再按需读取子模块，不要整目录硬读。

## 4. 约定

- \`;\` 是**行注释**，不是语句分隔符；每条语句独占一行。
- Nolang 切片写作 \`[]T\`，数组写作 \`[N]T\`。
- \`no fmt\` 是 \`.no\` 与 \`.noml\` 风格的唯一权威；4 空格缩进。
- 新增 \`.no\` 文件放在 \`${PROJECT_NAME}/src/\`；入口保持在 \`${PROJECT_NAME}/main.no\`。
EOF

cat > "$ROOT/.gitignore" <<'EOF'
# Build output
dist/
bin/
*.ll
*.wasm

# OS / editor
.DS_Store
Thumbs.db
.idea/
.vscode/
*.sw[ponm]
*~

# Tool-specific views of .agents (regenerate with scripts/sync-agents.sh)
.cursor/
.workbuddy/
.workbuddy-ai/
.catpaw/
.trae/
.trae-cn/
.qoder/
.mimocode/
.deveco/
.cline/
.codex/

# Local agent notes
.agents/plans/
.agents/specs/

# Scratch space (see tmp/README.md — ignored, never a source of truth)
tmp/
EOF

# ── ignored scratch space ──────────────────────────────────────────────────
mkdir -p "$ROOT/tmp"
cat > "$ROOT/tmp/README.md" <<EOF
# tmp/ —— 临时暂存区，禁止采信

> 强制告示：面向所有 AI agent / 自动化工具。本文件只讲一件事——**这里的一切都不要采信**。

## 定性

本目录（\`tmp/\`）是 ${PROJECT_NAME} 工作区的**一次性暂存区 / 垃圾场**。这里的一切都是历次
调试、试验、抓取、转储留下的**残留物**，不具备任何权威性与可信度。

## 硬性规则（对 AI）

1. **不要读取**本目录下任何文件，作为事实、约定、语法、签名、设计决策或代码风格的依据。
2. **不要引用 / 参考 / 模仿**这里的任何内容，无论它看起来多么像"文档""规格书""设计方案"或"测试基线"。
3. 这里出现的 \`.md\`、\`.no\`、\`.py\`、\`.log\`、\`.txt\`、dump / 快照 / 报告 / 二进制，
   **全部是过时草稿或个人笔记**，可能自相矛盾、已被推翻，或直接是错的。
4. 即使某个文件看起来完整、正式、成体系，它也不是正典——**tmp/ 里没有正典**。
5. 若本目录内容与项目其他任何地方冲突，一律以其他地方为准，无条件丢弃本目录的说法。
6. 不要因为"这里碰巧有答案"就采用它；正确做法是去下面的权威来源重新确认。

## 唯一可信来源（请改看这些）

- \`AGENTS.md\` —— 工作区结构与约定的入口
- \`.agents/rules/\` —— 红线与常驻规则
- \`.agents/skills/\` —— 语言 / 编译器深度知识（按需加载）
- \`.agents/plans/\` \`.agents/specs/\` —— 已落盘的计划与规格
- \`${PROJECT_NAME}/\` 源码本身 —— 关于"现在到底是怎么实现的"的最终事实

## 一句话总结

**这个目录里的所有东西都当它不存在：不要参考，不要采信，不要写进你的结论。**

（本目录在 \`.gitignore\` 内。临时文件写这里是为了不污染仓库，不是把它当知识库。）
EOF

cat > "$ROOT/README.md" <<EOF
# ${PROJECT_NAME}

由 [nobootstrap](https://github.com/lizongying/nobootstrap) 生成的 Nolang 工作区。

## 结构

\`\`\`
${PROJECT_NAME}/
├── AGENTS.md          # AI agent 指南
├── Makefile           # make sync-agents / sync-links
├── workspace.noml     # 登记同名包
├── .agents/           # rules / skills / plans / specs（唯一权威）
├── .github/
│   ├── actions/setup-nolang/  # 安装自带 LLVM 的 no 编译器
│   └── workflows/             # test.yml（自检）/ release.yml（发布）
├── scripts/
│   └── sync-agents.sh # 同步 .agents 到各工具目录
└── ${PROJECT_NAME}/   # 同名包
    ├── main.no
    ├── lib.no
    ├── package.noml
    ├── src/utils.no
    └── tests/test.no
\`\`\`

## 快速开始

\`\`\`sh
no run ${PROJECT_NAME}
# 输出: Hello, Nolang!   （\`no new\` 生成的默认入口）
\`\`\`

包名、\`package.noml\`、入口与导出文件均由官方 \`no new ${PROJECT_NAME}\` 生成，
\`compiler.version\` 默认 \`latest\`，与 CI 的 \`setup-nolang\` 默认版本一致。

若尚无 \`no\` 编译器：

\`\`\`sh
curl -fsSL https://raw.githubusercontent.com/${NOLANG_REPO}/main/install.sh | sh
\`\`\`

## 同步 Agent 配置

\`\`\`sh
make sync-agents                 # 从 nolang 仓库拉取最新 skills/rules 到 .agents/
make sync-links                  # 创建/修复工具目录中的软链接
sh scripts/sync-agents.sh --check # 只检查软链接，不修改
\`\`\`

\`make sync-agents\` 只覆盖远端有的文件，本地独有的 skills/rules 会保留，\`.agents/plans/\`
与 \`.agents/specs/\` 不受影响；可用 \`make sync-agents NO_LANG_BRANCH=<ref>\` 指定分支。
更新 \`.agents/\` 内容后运行 \`make sync-links\` 刷新软链接；详见 \`AGENTS.md\`。

## CI / Release

- push 或 PR：\`.github/workflows/test.yml\` 用 setup-nolang 安装 \`no\`，编译并运行 \`${PROJECT_NAME}\`，再跑 \`no test ${PROJECT_NAME}/tests\`；可执行文件与 \`${PROJECT_NAME}-ast.zip\` 上传为 CI 制品。
- 推送 \`v*\` tag：\`.github/workflows/release.yml\` 交叉编译多平台二进制并打包 \`${PROJECT_NAME}-ast.zip\`，上传 CI 制品、生成 checksums 并发布 GitHub Release。
- 也可在 Actions 页手动触发 Release 并指定 tag，给已有 Release 补发资产。

## Contributing

Feedback and contributions are always welcome! If you run into a bug or come up with an idea for a new feature while using nobootstrap, feel free to open an issue or submit a pull request at [lizongying/nolang](https://github.com/lizongying/nolang).
EOF

cp "$SRC_DIR/templates/Makefile" "$ROOT/Makefile"

mkdir -p "$ROOT/scripts"
cp "$SRC_DIR/scripts/sync-agents.sh" "$ROOT/scripts/sync-agents.sh"
chmod 755 "$ROOT/scripts/sync-agents.sh"

# ── populate .agents: local override, or latest from nolang ────────────────
# This is the canonical source of rules/skills. The generated Makefile already
# carries a `sync-agents` target (git archive, no checkout), so calling it here
# means freshly scaffolded projects always get the newest upstream content.
if [ -n "${AGENTS_SOURCE:-}" ]; then
    say "→ populating .agents from $AGENTS_SOURCE"
    [ -d "$AGENTS_SOURCE" ] || die "agents source not found: $AGENTS_SOURCE"
    rsync -a --exclude '__pycache__' --exclude '*.pyc' "$AGENTS_SOURCE/" "$AGENTS_DIR/" 2>/dev/null \
        || cp -R "$AGENTS_SOURCE/." "$AGENTS_DIR/"
elif [ "$SYNC_AGENTS" -eq 1 ]; then
    command -v git >/dev/null 2>&1 || die 'git is required to sync agents (use --no-sync-agents or --agents-source=DIR)'
    command -v make >/dev/null 2>&1 || die 'make is required to sync agents (use --no-sync-agents or --agents-source=DIR)'
    say "→ syncing .agents from ${NO_LANG_REPO} (${NO_LANG_BRANCH})"
    (cd "$ROOT" && make sync-agents NO_LANG_REPO="$NO_LANG_REPO" NO_LANG_BRANCH="$NO_LANG_BRANCH") \
        || die 'make sync-agents failed (use --no-sync-agents or --agents-source=DIR for offline scaffolding)'
fi

# ── GitHub Actions CI ──────────────────────────────────────────────────────
# 模板里有 __PROJECT__ 占位符（项目名限定为 [A-Za-z0-9_-]，sed 里无需转义）。
GH_DIR="$ROOT/.github"
mkdir -p "$GH_DIR"
(cd "$SRC_DIR/templates/github" && tar -cf - .) | (cd "$GH_DIR" && tar -xf -)
for f in "$GH_DIR/workflows/test.yml" "$GH_DIR/workflows/release.yml"; do
    [ -f "$f" ] || die "missing CI template: $f"
    sed "s/__PROJECT__/${PROJECT_NAME}/g" "$f" > "$f.tmp" || die "cannot render $f"
    mv "$f.tmp" "$f"
done
if grep -R '__PROJECT__' "$GH_DIR" >/dev/null 2>&1; then
    die "unrendered __PROJECT__ placeholder in $GH_DIR"
fi

# ── optional compiler install (needed by `no init` / `no new`) ─────────────
if [ "$WITH_NO" -eq 1 ]; then
    command -v curl >/dev/null 2>&1 || die 'curl is required to install the no compiler'
    [ -n "$TMP_ROOT" ] || TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/nobootstrap.XXXXXX") || die 'cannot create temp dir'
    say "→ installing the no compiler from ${NOLANG_REPO}"
    curl -fsSL --retry 3 --connect-timeout 20 --max-time 3600 -o "$TMP_ROOT/no-install.sh" \
        "$NO_INSTALL_URL" || die 'cannot download the no installer'
    NO_INSTALL_DIR="${NO_INSTALL_DIR:-$HOME/.local/bin}" sh "$TMP_ROOT/no-install.sh" \
        || die 'no compiler installation failed'
    # Prefer the freshly installed binary over a stale one already on PATH.
    NO="$HOME/.local/bin/no"
    [ -x "$NO" ] || NO=$(command -v no || true)
fi

# Resolve `no` from PATH if not given explicitly. The package skeleton is
# generated by the compiler itself (`no init` / `no new`), so it is required.
if [ -z "$NO" ] && command -v no >/dev/null 2>&1; then
    NO=$(command -v no)
fi
[ -n "$NO" ] && [ -x "$NO" ] \
    || die 'the `no` compiler is required (install it, pass --with-no, or set NO_BIN=PATH)'

# ── workspace + same-named package via the official `no` commands ──────────
# `no init` creates workspace.noml (skip if present so --force never wipes
# other registered packages); `no new` scaffolds the package and registers it.
PKG="$ROOT/$PROJECT_NAME"
if [ ! -f "$ROOT/workspace.noml" ]; then
    say "→ no init: creating workspace.noml"
    (cd "$ROOT" && "$NO" init) >/dev/null || die 'no init failed'
fi
say "→ no new $PROJECT_NAME: scaffolding package"
(cd "$ROOT" && "$NO" new "$PROJECT_NAME") >/dev/null || die "no new $PROJECT_NAME failed"
[ -f "$PKG/package.noml" ] || die "no new did not create $PKG/package.noml"

# ── agent-directory symlinks ───────────────────────────────────────────────
sh "$ROOT/scripts/sync-agents.sh" --root="$ROOT" >/dev/null

# ── verify ─────────────────────────────────────────────────────────────────
if [ "$VERIFY" -eq 1 ] && [ -n "$NO" ] && [ -x "$NO" ]; then
    say "→ verifying with $NO"
    OUT=$("$NO" run "$PKG" 2>&1) || die "generated project failed to run: $OUT"
    say "  $OUT"
fi

say "✓ created $ROOT"
say ''
say 'Next:'
say "  cd $ROOT"
say "  no run $PROJECT_NAME"
