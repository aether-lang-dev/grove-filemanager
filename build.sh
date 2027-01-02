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
# The driver is linked because aether-ui's build.sh stopped linking it by
# default (8465384d): a release build has no test socket in it at all unless
# the build asks for one. Grove always asks — the specs drive the real
# window over it — but whether the socket LISTENS is still the app's
# decision: Grove opens its port only when AETHER_UI_TEST_PORT is set.
export AETHER_UI_WITH_DRIVER=1
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
UI="$ROOT/ext/aether-ui"

# The first release with fs.setxattr, encoding.text_decode and
# os.spawn_detached was 0.1020.0. 0.1025.0 tells GCC 15 and 16 not to pass one
# caller's constant to another's call (aether#4111), as they could at -O2. 0.1027.0
# mends a good deal on Windows, and std.recoverable takes options. 0.1035.0 tells
# Windows which versions a program knows, without which nothing behind a sheet is
# dimmed on Windows 11, and lets a closure use a `_e` of the function round it.
# 0.1061.0 has unicode.upper. 0.1062.0 warns of a closure given for a plain ptr.
AETHER_PIN=0.1062.0
have="$(ae version 2>/dev/null | sed -n '1s/^ae \([0-9.]*\).*/\1/p')"
if [ "$(printf '%s\n' "$AETHER_PIN" "${have:-0}" | sort -V | head -1)" != "$AETHER_PIN" ]; then
    echo "error: Grove needs Aether $AETHER_PIN or later; ${have:-no ae} is on PATH. Try: ae version install v$AETHER_PIN" >&2
    exit 1
fi

if [ ! -d "$UI/ui" ]; then
    echo "error: ext/aether-ui is missing. Run: git submodule update --init --recursive ext/aether-ui" >&2
    exit 1
fi
# Its vector drawing is made with a package that is a submodule of its own.
if [ ! -f "$UI/deps/ae2d/ae2d/scene.ae" ]; then
    echo "error: ext/aether-ui/deps/ae2d is missing. Run: git submodule update --init --recursive ext/aether-ui" >&2
    exit 1
fi

SOURCE="$ROOT/app/main.ae"
IF_CHANGED=
for arg in "$@"; do
    if [ "$arg" = --if-changed ]; then IF_CHANGED=1; else SOURCE="$arg"; fi
done
if [ ! -f "$SOURCE" ]; then
    echo "error: no such source file: $SOURCE" >&2
    exit 1
fi

NAME="$(basename "$SOURCE" .ae)"
[ "$NAME" = "main" ] && NAME="grove"

# What it is made of, by what is in the files: their dates say nothing where the
# tree was copied from another machine. With --if-changed, nothing is built when
# the last build was of the same.
MADE="$ROOT/build/.made_$NAME"
now="$have $({ cksum < "$SOURCE"; cd "$ROOT"; find app build.sh ext/aether-ui/build.sh ext/aether-ui/ui ext/aether-ui/vg ext/aether-ui/deps/ae2d ext/aether-ui/backend ext/extra-cryptography -type f |
    LC_ALL=C sort | tr '\n' '\0' | xargs -0 cksum; } | cksum)"
if [ -n "$IF_CHANGED" ] && [ -x "$ROOT/build/$NAME" ] && [ "$(cat "$MADE" 2>/dev/null)" = "$now" ]; then exit 0; fi
rm -f "$MADE"

# aetherc resolves `import ui`, `import vg` and `import explorer` from
# AETHER_LIB_DIR (aether #413): the toolkit checkout holds ui/ and vg/, this
# repo's app/ holds the explorer's own modules.
export AETHER_LIB_DIR="$ROOT/app:$UI:$UI/deps/ae2d:$ROOT/ext/extra-cryptography"

# The toolkit's build.sh decides which contrib libraries to link by grepping
# the source's OWN directory for their imports — and a source at the repo
# root (a user's my-explorer.ae, say) has the whole tree under it, ext/
# aether-ui's video_frame among them, so the link line asks for FFmpeg and
# fails. Stage the entry in a directory of its own: the check sees the
# entry and nothing else. Imports resolve from AETHER_LIB_DIR, so the copy
# loses nothing.
STAGE="$ROOT/build/.entry"
mkdir -p "$STAGE"
cp "$SOURCE" "$STAGE/$(basename "$SOURCE")"
STAGED="$STAGE/$(basename "$SOURCE")"

# The toolkit's build.sh writes to build/ relative to the CURRENT directory,
# so run it from here and the binary lands in this repo's build/ already.
mkdir -p "$ROOT/build"

(cd "$ROOT" && "$UI/build.sh" "$STAGED" "$NAME") > "$ROOT/build/.last_build.log" 2>&1 || {
    cat "$ROOT/build/.last_build.log" >&2
    exit 1
}
[ -x "$ROOT/build/$NAME" ] || { cat "$ROOT/build/.last_build.log" >&2; exit 1; }
echo "$now" > "$MADE"
# What the compiler has to say of Grove's own source, said though it was built.
awk -v RS= -v ORS='\n\n' '/^warning/ && /\/app\/|\/\.entry\//' "$ROOT/build/.last_build.log" >&2
echo "built: build/$NAME"