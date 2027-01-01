#!/usr/bin/env bash
# tools/shot.sh — screenshot the real window, light or dark.
#
#   tools/shot.sh <name> [ENV=VAL ...]
#
# Starts build/grove headless (but for GTK's window, whose first picture is often
# blank when it is never put up: xvfb-run will do) on a free port, waits for the driver to say it
# is listening, grabs GET /screenshot, and stops the app by its own pid. The
# picture lands in shots/<name>.png.
#
#   tools/shot.sh details EXPLORER_START=/tmp/bigdir
#   tools/shot.sh dark    GROVE_STATE=a-state-file-that-says-dark
#
# A picture of something that takes doing — several tabs open, a search
# running — needs the app driven before it is taken. Put a script at
# tools/shots/<name>.sh and it is run, with the port as $1, after the app is
# up and before the shutter; the picture is then reproducible from the repo
# rather than from whatever was clicked.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${1:?usage: tools/shot.sh <name> [ENV=VAL ...]}"
shift

PORT=$((9500 + RANDOM % 400))
mkdir -p "$ROOT/shots"

# The app's own state file, a fresh temporary one — unless the caller names
# one in ENV=VAL, which is how "the tabs come back when the app restarts"
# is photographed: run the app twice over the same file.
env GROVE_STATE="${GROVE_STATE:-/tmp/grove-shot-state-$$.json}" \
    "$@" AETHER_UI_TEST_PORT=$PORT AETHER_UI_HEADLESS=window \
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

# Whatever this picture takes to set up.
drive="$ROOT/tools/shots/$NAME.sh"
if [ -x "$drive" ]; then
    "$drive" "$PORT" || { echo "$drive failed" >&2; kill "$app" 2>/dev/null; exit 1; }
fi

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