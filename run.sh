#!/usr/bin/env bash
# run.sh — build if needed, then run Grove.
#
#   ./run.sh                     open your home folder
#   ./run.sh /some/folder        open a folder
#   EXPLORER_DEMO=grouped ./run.sh
#
# A folder can also be named by EXPLORER_START, which is what the tests and
# the screenshots use; an argument wins over it.
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"

if [ ! -x "$ROOT/build/grove" ] || [ "$ROOT/app/main.ae" -nt "$ROOT/build/grove" ]; then
    "$ROOT/build.sh"
fi

if [ "$#" -gt 0 ]; then
    export EXPLORER_START="$1"
fi

exec "$ROOT/build/grove"