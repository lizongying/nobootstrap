#!/bin/sh
# End-to-end smoke test for nobootstrap. No network required.
# A `no` binary is required now that the package skeleton is scaffolded by
# `no init` / `no new`; set NO_BIN or have `no` on PATH. The generated project
# is also compiled and run with that binary.

set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/nobootstrap-test.XXXXXX")
trap 'rm -rf "$WORK"' EXIT HUP INT TERM

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { printf '  ok  %s\n' "$*"; }

BOOT="$SRC/bootstrap.sh"

# The package skeleton comes from the compiler itself, so a `no` binary is
# mandatory. Resolve it once and export so every bootstrap call uses the same.
NOB="${NO_BIN:-}"
if [ -z "$NOB" ] && command -v no >/dev/null 2>&1; then
    NOB=$(command -v no)
fi
if [ -z "$NOB" ] || [ ! -x "$NOB" ]; then
    fail 'no compiler not found (set NO_BIN or put `no` on PATH)'
fi
NO_BIN="$NOB"
export NO_BIN

# No agents are vendored anymore: bootstrap fetches them from nolang by default.
# For this offline test, feed it a minimal local fixture via --agents-source.
FIXTURE="$WORK/agents-fixture"
mkdir -p "$FIXTURE/skills/nolang-app" "$FIXTURE/rules" "$FIXTURE/plans" "$FIXTURE/specs"
printf '# nolang-app\n' > "$FIXTURE/skills/nolang-app/SKILL.md"
printf '# nolang rules\n' > "$FIXTURE/rules/nolang-red-lines.md"
EXTRA="--no-verify --agents-source=$FIXTURE"

cd "$WORK"
sh "$BOOT" --src="$SRC" $EXTRA demo-app >/dev/null 2>&1 || fail 'bootstrap exited non-zero'

ROOT="$WORK/demo-app"
for f in AGENTS.md CONTRIBUTING.md Makefile README.md LICENSE workspace.noml .gitignore tmp/README.md \
         .agents/skills/nolang-app/SKILL.md .agents/rules/nolang-red-lines.md \
         scripts/sync-agents.sh \
         .github/actions/setup-nolang/action.yml \
         .github/workflows/test.yml .github/workflows/release.yml \
         demo-app/main.no demo-app/lib.no demo-app/package.noml \
         demo-app/src/utils.no demo-app/tests/test.no; do
    [ -f "$ROOT/$f" ] || fail "missing $f"
done
ok 'generated files'

grep -F -q 'MIT License' "$ROOT/LICENSE" || fail 'LICENSE is not MIT'
grep -F -q "Copyright (c) $(date +%Y) demo-app" "$ROOT/LICENSE" \
    || fail 'LICENSE not rendered with project name / year'
if grep -Eq '__PROJECT__|__YEAR__' "$ROOT/LICENSE"; then
    fail 'unrendered placeholder in LICENSE'
fi
grep -F -q '[MIT License](LICENSE)' "$ROOT/README.md" \
    || fail 'README.md does not point to LICENSE'
ok 'LICENSE defaults to MIT with rendered copyright'

# bootstrap must not depend on a vendored agents snapshot, and must invoke the
# generated Makefile's sync-agents by default.
if grep -F -q 'templates/agents' "$BOOT"; then
    fail 'bootstrap.sh still references vendored templates/agents'
fi
grep -F -q 'make sync-agents' "$BOOT" \
    || fail 'bootstrap.sh does not call make sync-agents by default'
ok 'agents are fetched from nolang, not vendored'

# The package skeleton must come from the official `no init` / `no new`, not
# from hardcoded heredocs in bootstrap.sh.
grep -F -q '"$NO" init' "$BOOT" \
    || fail 'bootstrap.sh does not call `no init`'
grep -F -q '"$NO" new "$PROJECT_NAME"' "$BOOT" \
    || fail 'bootstrap.sh does not call `no new`'
if grep -F -q 'cat > "$PKG/package.noml"' "$BOOT"; then
    fail 'bootstrap.sh still hardcodes the package skeleton'
fi
ok 'package skeleton is scaffolded by no init / no new'

# --no-sync-agents must scaffold offline with an intact .agents/ skeleton.
mkdir -p "$WORK/offline"
cd "$WORK/offline"
sh "$BOOT" --src="$SRC" --no-verify --no-sync-agents offline-app >/dev/null 2>&1 \
    || fail '--no-sync-agents bootstrap failed'
for sub in plans rules skills specs; do
    [ -d "$WORK/offline/offline-app/.agents/$sub" ] \
        || fail "--no-sync-agents missing .agents/$sub"
done
sh "$WORK/offline/offline-app/scripts/sync-agents.sh" --root="$WORK/offline/offline-app" --check >/dev/null 2>&1 \
    || fail '--no-sync-agents links broken'
ok '--no-sync-agents scaffolds offline with a full .agents/ skeleton'

cd "$WORK"
grep -F -q 'tmp/' "$ROOT/.gitignore" || fail '.gitignore does not ignore tmp/'
grep -F -q '都不要采信' "$ROOT/tmp/README.md" || fail 'tmp/README.md is not an ignore warning'
ok 'tmp/ ignored with an ignore warning'

grep -F -q 'sync-agents:' "$ROOT/Makefile" \
    || fail 'generated Makefile has no sync-agents target'
grep -F -q 'github.com/lizongying/nolang.git' "$ROOT/Makefile" \
    || fail 'generated Makefile has no upstream nolang repo'
if grep -E -q '^[[:space:]]+git[[:space:]]+[^#]*checkout' "$ROOT/Makefile"; then
    fail 'generated Makefile uses git checkout (must use git archive)'
fi
grep -F -q 'make sync-agents' "$ROOT/AGENTS.md" \
    || fail 'AGENTS.md does not document make sync-agents'
grep -F -q 'make sync-agents' "$ROOT/CONTRIBUTING.md" \
    || fail 'CONTRIBUTING.md does not document make sync-agents'
grep -F -q '面向开发者' "$ROOT/CONTRIBUTING.md" \
    || fail 'CONTRIBUTING.md missing developer-doc guidance'
grep -F -q '[`CONTRIBUTING.md`](CONTRIBUTING.md)' "$ROOT/README.md" \
    || fail 'README.md does not point to CONTRIBUTING.md'
grep -F -q 'demo-app' "$ROOT/CONTRIBUTING.md" \
    || fail 'CONTRIBUTING.md not rendered with project name'
if grep -q '__PROJECT__' "$ROOT/CONTRIBUTING.md"; then
    fail 'unrendered __PROJECT__ placeholder in CONTRIBUTING.md'
fi
ok 'CONTRIBUTING.md documents the developer/user doc split'
if command -v make >/dev/null 2>&1; then
    make -C "$ROOT" -n sync-agents >/dev/null 2>&1 \
        || fail 'generated Makefile sync-agents target does not parse'
fi
ok 'generated Makefile exposes sync-agents'

grep -q 'Build demo-app' "$ROOT/.github/workflows/test.yml" \
    || fail 'CI test.yml not rendered with project name'
grep -q 'entry: demo-app' "$ROOT/.github/workflows/release.yml" \
    || fail 'CI release.yml not rendered with project name'
if grep -R '__PROJECT__' "$ROOT/.github" >/dev/null 2>&1; then
    fail 'unrendered __PROJECT__ placeholder in generated CI'
fi
ok 'CI workflows rendered with project name'

grep -F -q 'no pack -o dist/demo-app-ast.zip' "$ROOT/.github/workflows/test.yml" \
    || fail 'CI test.yml does not pack ast.zip'
grep -F -q 'actions/upload-artifact' "$ROOT/.github/workflows/test.yml" \
    || fail 'CI test.yml does not upload executable / ast.zip'
grep -F -q "pack: 'true'" "$ROOT/.github/workflows/release.yml" \
    || fail 'CI release.yml does not enable AST packaging'
grep -F -q 'actions/upload-artifact' "$ROOT/.github/workflows/release.yml" \
    || fail 'CI release.yml does not upload release assets'
ok 'CI uploads executable and ast.zip'

WS=$(cat "$ROOT/workspace.noml")
case "$WS" in *"demo-app: './demo-app'"*) ;; *) fail "bad workspace.noml: $WS" ;; esac
ok 'workspace.noml registers same-named package'

PN=$(cat "$ROOT/demo-app/package.noml")
case "$PN" in *"version: 'latest'"*) ;; *) fail "package.noml does not default compiler.version to latest" ;; esac
ok 'package.noml defaults compiler.version to latest'

AG=$(cat "$ROOT/AGENTS.md")
case "$AG" in *'nolang-app'*'demo-app'*) ;; *) fail 'AGENTS.md not project-aware' ;; esac
ok 'AGENTS.md generated'

sh "$ROOT/scripts/sync-agents.sh" --root="$ROOT" --check >/dev/null 2>&1 \
    || fail 'agent links are not synced'
ok 'all tool directories link into .agents'

# --force must be idempotent.
sh "$BOOT" --src="$SRC" $EXTRA --force demo-app >/dev/null 2>&1 || fail '--force bootstrap failed'
sh "$ROOT/scripts/sync-agents.sh" --root="$ROOT" --check >/dev/null 2>&1 || fail 'links broken after --force'
ok '--force is idempotent'

# --here scaffold in an existing directory.
mkdir -p "$WORK/inplace"
cd "$WORK/inplace"
sh "$BOOT" --src="$SRC" $EXTRA --here >/dev/null 2>&1 || fail '--here bootstrap failed'
[ -f "$WORK/inplace/inplace/main.no" ] || fail '--here did not create same-named package'
sh "$WORK/inplace/scripts/sync-agents.sh" --root="$WORK/inplace" --check >/dev/null 2>&1 \
    || fail '--here links broken'
ok '--here scaffolds the current directory'

OUT=$("$NO_BIN" run "$ROOT/demo-app" 2>&1) || fail "no run failed: $OUT"
case "$OUT" in *'Hello, Nolang!'*) ;; *) fail "unexpected run output: $OUT" ;; esac
ok 'generated project compiles and runs with no (Hello, Nolang!)'

printf 'PASS: nobootstrap selftest\n'
