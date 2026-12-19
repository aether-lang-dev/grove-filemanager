#!/usr/bin/env bash
# tools/shot.sh — screenshot the real window, light or dark.
#
#   tools/shot.sh <name> [ENV=VAL ...]
#
# Starts build/grove headless on a free port, waits for the driver to say it
# is listening, grabs GET /screenshot, and stops the app by its own pid. The
# picture lands in shots/<name>.png.
#
#   tools/shot.sh details EXPLORER_START=/tmp/bigdir
#   tools/shot.sh dark    AETHER_UI_APPEARANCE=dark
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${1:?usage: tools/shot.sh <name> [ENV=VAL ...]}"
shift

PORT=$((9500 + RANDOM % 400))
mkdir -p "$ROOT/shots"

env "$@" AETHER_UI_TEST_PORT=$PORT AETHER_UI_HEADLESS=1 \
    "$ROOT/build/grove" > "$ROOT/build/.shot_$NAME.log" 2>&1 &
app=$!

up=0
for _ in $(seq 1 120); do
    if grep -q "AetherUIDriver: listening" "$ROOT/build/.shot_$NAME.log" 2>/dev/null; then
        up=1; break
    fi
    sleep 0.1
done
if [ "$up" != 1 ]; then
    echo "the app never opened its test port:" >&2
    sed 's/^/  /' "$ROOT/build/.shot_$NAME.log" >&2
    kill "$app" 2>/dev/null
    exit 1
fi

# Let the listing land and the second delivery paint.
sleep "${SHOT_WAIT:-2}"

code=$(curl -s -o "$ROOT/shots/$NAME.png" -w '%{http_code}' "localhost:$PORT/screenshot")
kill "$app" 2>/dev/null
wait "$app" 2>/dev/null

if [ "$code" != 200 ]; then
    echo "screenshot failed (HTTP $code):" >&2
    sed 's/^/  /' "$ROOT/build/.shot_$NAME.log" >&2
    rm -f "$ROOT/shots/$NAME.png"
    exit 1
fi
echo "shots/$NAME.png"