#!/bin/sh
# Sync templates/agents/{skills,rules} from the nolang repo.
# Mirrors the notools Makefile's sync-agents target, but exports the fetched
# commit with `git archive` instead of checking it out: no git checkout, and
# the local working tree is never touched. Local-only files already present
# under skills/rules are kept; plans/specs are left alone.
#
#   sh scripts/sync-agents-remote.sh [--repo=URL] [--branch=REF] [--agents-dir=DIR]
#
# Defaults: NO_LANG_REPO, NO_LANG_BRANCH, AGENTS_DIR (see --help).

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(dirname "$SCRIPT_DIR")

REPO=${NO_LANG_REPO:-https://github.com/lizongying/nolang.git}
BRANCH=${NO_LANG_BRANCH:-main}
AGENTS_DIR=${AGENTS_DIR:-templates/agents}

die() { printf 'sync-agents-remote: %s\n' "$*" >&2; exit 1; }

while [ "$#" -gt 0 ]; do
    case "$1" in
        --repo=*)       REPO=${1#*=}; shift ;;
        --repo)         [ "$#" -ge 2 ] || die '--repo needs a URL'; REPO=$2; shift 2 ;;
        --branch=*)     BRANCH=${1#*=}; shift ;;
        --branch)       [ "$#" -ge 2 ] || die '--branch needs a ref'; BRANCH=$2; shift 2 ;;
        --agents-dir=*) AGENTS_DIR=${1#*=}; shift ;;
        --agents-dir)   [ "$#" -ge 2 ] || die '--agents-dir needs a directory'; AGENTS_DIR=$2; shift 2 ;;
        -h|--help)
            cat <<'EOF'
Usage: sh scripts/sync-agents-remote.sh [options]

Fetch .agents/skills and .agents/rules from the nolang repo and copy them
into templates/agents/{skills,rules}. Local-only files are preserved.

Options:
  --repo=URL         git remote (default: https://github.com/lizongying/nolang.git)
  --branch=REF       branch/tag to fetch (default: main)
  --agents-dir=DIR   snapshot root (default: templates/agents, relative to repo root)

Environment: NO_LANG_REPO, NO_LANG_BRANCH, AGENTS_DIR
EOF
            exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
done

case "$AGENTS_DIR" in
    /*) ;;
    *)  AGENTS_DIR="$ROOT/$AGENTS_DIR" ;;
esac

for cmd in git tar rsync; do
    command -v "$cmd" >/dev/null 2>&1 || die "required command not found: $cmd"
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0 1 2 15

printf '==> Fetching .agents/{skills,rules} from %s (%s)...\n' "$REPO" "$BRANCH"
git init -q "$tmp/repo"
git -C "$tmp/repo" remote add origin "$REPO"
git -C "$tmp/repo" fetch -q --depth=1 origin "$BRANCH"
git -C "$tmp/repo" archive FETCH_HEAD .agents/skills .agents/rules > "$tmp/agents.tar"
tar -xf "$tmp/agents.tar" -C "$tmp"

mkdir -p "$AGENTS_DIR/skills" "$AGENTS_DIR/rules"
rsync -a "$tmp/.agents/skills/" "$AGENTS_DIR/skills/"
rsync -a "$tmp/.agents/rules/" "$AGENTS_DIR/rules/"
printf '==> Done. Skills -> %s/skills/, rules -> %s/rules/\n' "$AGENTS_DIR" "$AGENTS_DIR"
