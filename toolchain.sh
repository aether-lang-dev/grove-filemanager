#!/usr/bin/env bash
# toolchain.sh — the Aether this repo builds with.
#
#   ./toolchain.sh          build the pinned commit into build/toolchain
#   . ./toolchain.sh        (what build.sh and run_tests.sh do) use it
#
# Grove is ahead of the releases for now: it wants fs.setxattr,
# encoding.text_decode and os.spawn_detached, which came with
# https://github.com/aether-lang-dev/aether/pull/4171. That is merged, and
# this is the commit of 0.1020.0, which was not yet released when it was
# pinned (2026-12-23). So it is built here, privately: nothing under
# ~/.aether, no shell file and no other repo is touched.
#
# When 0.1020.0 or later is released, delete this file and its two uses.
AETHER_COMMIT=bdd2d7c7b23cd1fdf890f03182cafd4457f12967

_tc_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/build/toolchain"

if [ "${BASH_SOURCE[0]}" != "$0" ]; then
    if [ "$(cat "$_tc_root/commit" 2>/dev/null)" != "$AETHER_COMMIT" ]; then
        echo "error: Grove's pinned Aether is not built. Run: ./toolchain.sh" >&2
        exit 1
    fi
    export AETHER_HOME="$_tc_root"
    export PATH="$_tc_root/bin:$PATH"
    return 0
fi

set -e
mkdir -p "$_tc_root/src"
cd "$_tc_root/src"
[ -d .git ] || git init -q
git fetch -q --depth 1 https://github.com/aether-lang-dev/aether.git "$AETHER_COMMIT"
git checkout -q --detach FETCH_HEAD
./install.sh "$_tc_root" < /dev/null > "$_tc_root/install.log" 2>&1 || {
    tail -40 "$_tc_root/install.log" >&2
    exit 1
}
echo "$AETHER_COMMIT" > "$_tc_root/commit"
echo "built: $("$_tc_root/bin/ae" version | head -1) at ${AETHER_COMMIT:0:9}"
