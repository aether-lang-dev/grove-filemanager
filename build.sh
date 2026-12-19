#!/usr/bin/env bash
# build.sh — build Grove (the file explorer).
#
#   ./build.sh                 build app/main.ae into build/grove
#   ./build.sh app/other.ae    build any other entry point
#
# The toolkit's own build.sh does the compile and link (it knows the backend
# sources and the per-platform link line); this wraps it, puts the binary in
# this repo's build/ rather than the toolkit's, and points the module search
# path at the toolkit checkout so `import ui` resolves from here.
#
# The driver is always linked (aether-ui's build.sh compiles the test server
# in); whether it LISTENS is the app's decision — Grove opens its port only
# when AETHER_UI_TEST_PORT is set, so no release ships a socket.
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
UI="$ROOT/ext/aether-ui"

if [ ! -d "$UI/ui" ]; then
    echo "error: ext/aether-ui is missing. Run: git submodule update --init" >&2
    exit 1
fi

SOURCE="$ROOT/app/main.ae"
for arg in "$@"; do SOURCE="$arg"; done

NAME="$(basename "$SOURCE" .ae)"
[ "$NAME" = "main" ] && NAME="grove"

# aetherc resolves `import ui`, `import vg` and `import explorer` from
# AETHER_LIB_DIR (aether #413): the toolkit checkout holds ui/ and vg/, this
# repo's app/ holds the explorer's own modules.
export AETHER_LIB_DIR="$ROOT/app:$UI"

# The toolkit's build.sh writes to build/ relative to the CURRENT directory,
# so run it from here and the binary lands in this repo's build/ already.
mkdir -p "$ROOT/build"
(cd "$ROOT" && "$UI/build.sh" "$SOURCE" "$NAME") > "$ROOT/build/.last_build.log" 2>&1 || {
    cat "$ROOT/build/.last_build.log" >&2
    exit 1
}
[ -x "$ROOT/build/$NAME" ] || { cat "$ROOT/build/.last_build.log" >&2; exit 1; }
echo "built: build/$NAME"