#!/bin/sh
# nobootstrap — one-command Nolang workspace generator.
#
#   curl -fsSL https://raw.githubusercontent.com/lizongying/nobootstrap/main/install.sh | sh -s -- myapp
#   curl -fsSL https://raw.githubusercontent.com/lizongying/nobootstrap/main/install.sh | sh -s -- --here myapp
#
# The installer only downloads the generator + templates, then runs bootstrap.sh.
# Set NO_BOOTSTRAP_SRC to a local checkout to skip the download.

set -eu

REPO="${NO_BOOTSTRAP_REPO:-lizongying/nobootstrap}"
BRANCH="${NO_BOOTSTRAP_BRANCH:-main}"
TMP_ROOT=''

say() { printf '%s\n' "$*"; }
die() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }
cleanup() { [ -n "$TMP_ROOT" ] && [ -d "$TMP_ROOT" ] && rm -rf "$TMP_ROOT"; return 0; }
trap cleanup EXIT HUP INT TERM

SRC_DIR="${NO_BOOTSTRAP_SRC:-}"
if [ -z "$SRC_DIR" ]; then
    command -v curl >/dev/null 2>&1 || die 'curl is required'
    command -v tar >/dev/null 2>&1 || die 'tar is required'
    TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/nobootstrap-install.XXXXXX") || die 'cannot create temp dir'
    ARCHIVE="$TMP_ROOT/src.tar.gz"
    say "→ fetching nobootstrap (${REPO}@${BRANCH})"
    curl -fsSL --retry 3 --connect-timeout 20 --max-time 3600 \
        -o "$ARCHIVE" "https://github.com/${REPO}/archive/refs/heads/${BRANCH}.tar.gz" \
        || die "cannot download ${REPO}"
    tar -xzf "$ARCHIVE" -C "$TMP_ROOT" || die 'cannot unpack archive'
    SRC_DIR=$(find "$TMP_ROOT" -mindepth 1 -maxdepth 1 -type d -name 'nobootstrap-*' | head -n 1)
    [ -n "$SRC_DIR" ] || die 'archive does not contain nobootstrap sources'
fi

[ -f "$SRC_DIR/bootstrap.sh" ] || die "not a nobootstrap checkout: $SRC_DIR"

# bootstrap.sh resolves templates relative to itself. Keep NO_BOOTSTRAP_SRC set
# so nested calls behave the same way.
NO_BOOTSTRAP_SRC="$SRC_DIR"
export NO_BOOTSTRAP_SRC
sh "$SRC_DIR/bootstrap.sh" "$@"
