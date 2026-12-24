#!/usr/bin/env bash
# run_tests.sh — everything, green before every commit.
#
#   ./run_tests.sh             unit specs, then the AetherUIDriver specs
#   ./run_tests.sh unit        only the window-less specs
#   ./run_tests.sh ui          only the driver specs
#   ./run_tests.sh ui safety   only the ones whose name holds "safety"
#
# The unit specs are plain Aether programs over std.spec: they build their
# own folders under a temporary directory and never read or change the real
# home folder, the trash or the app's settings.
#
# The UI specs drive the real, running app over its HTTP test server, built
# with the driver armed and started with AETHER_UI_TEST_PORT and
# AETHER_UI_HEADLESS=1.
#
# Each spec runs on its own — its own app, port, fixture folder, state file
# and trash — so a few run at once (GROVE_JOBS, 8 unless set). What each
# printed is shown whole, in order.
set -u

# Headless, GTK never puts the window up, so nothing is under the pointer when
# a file is let go. A spec that says "needs a window up" has one on Linux, on
# xvfb's screen when there is no other. The rest stay headless, where a dialog
# or a link is noted and not opened.
if [ "$(uname)" = Linux ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
    export GROVE_OWN_SCREENS=1
    exec xvfb-run -a -s "-screen 0 1400x1000x24" "$0" "$@"
fi

ROOT="$(cd "$(dirname "$0")" && pwd)"
export AETHER_LIB_DIR="$ROOT/app:$ROOT/ext/aether-ui/tests/lib:$ROOT/ext/aether-ui:$ROOT/ext/extra-cryptography"
WHAT="${1:-all}"
ONLY="${2:-}"
JOBS="${GROVE_JOBS:-8}"
# With nobody logged on, Windows has 768 KB for all the windows of all that
# runs, which is about 1,700 of them: two apps at once use it up.
UI_JOBS="$JOBS"
case "$(uname)" in MINGW*|MSYS*) UI_JOBS=1 ;; esac
WORK="$(mktemp -d /tmp/grove-tests.XXXXXX)"
OTHER=""
finish() {
    case "$OTHER" in
        "") ;;
        /dev/shm/*) rm -rf "$OTHER" ;;
        *) hdiutil detach -quiet -force "$OTHER" ;;
    esac
    rm -rf "$WORK"
}
trap finish EXIT
fails=0

# A second volume, small, for what happens between two: a disk image on a
# Mac, and memory on Linux. Elsewhere those specs are skipped, and say so.
second_volume() {
    if [ "$(uname)" = Darwin ]; then
        hdiutil create -quiet -size 60m -fs APFS -volname grove-tests "$WORK/second.dmg" &&
            hdiutil attach -quiet -nobrowse -mountpoint "$WORK/second" "$WORK/second.dmg" &&
            OTHER="$WORK/second"
        [ -n "$OTHER" ] && export GROVE_OTHER_VOLUME="$OTHER"
    elif [ "$(uname)" = Linux ] && [ -w /dev/shm ]; then
        OTHER="$(mktemp -d /dev/shm/grove-tests.XXXXXX)"
        export GROVE_OTHER_VOLUME="$OTHER"
    fi
}

unit_one() {   # spec, name, index
    (cd "$ROOT/tests/unit" && ae run "$1")
}

ui_one() {     # spec, name, index
    local spec="$1" name="$2" port=$((9400 + $$ % 40 * 20 + $3)) app up=0 rc
    local own="$WORK/$name"
    mkdir -p "$own"
    # As the app writes a path, C:/ and all, for a spec to compare with.
    command -v cygpath >/dev/null && own="$(cygpath -m "$own")"
    # The app's own state file, fresh for every spec: a spec must not read
    # or change the real home folder's settings, and "the tabs come back
    # when the app restarts" must not make one run differ from the next.
    # And a trash of the spec's own: trashing a file must never reach the
    # real one.
    export GROVE_FIXTURE="$own/grove-fixture" GROVE_STATE="$own/state.json"
    export GROVE_TRASH="$own/trash" EXPLORER_START="$own/grove-fixture"
    # One that says "starts with a damaged state" has one, and a good one from
    # before it.
    if grep -q "starts with a damaged state" "$ROOT/tests/ui/$name.ae"; then
        printf '{ "version": 1, "bookm' > "$own/state.json"
        printf '{"version":1,"tabs":[],"bookmarks":["Kept from before","%s"]}' \
            "$own/grove-fixture/Documents" > "$own/state.json.prev"
    fi
    # One that says "starts at home, in the dark" has the fixture for a home,
    # and a look that was chosen before.
    local home="$HOME" start="$EXPLORER_START"
    if grep -q "starts at home, in the dark" "$ROOT/tests/ui/$name.ae"; then
        home="$own/grove-fixture"
        start=
        printf '{"version":1,"tabs":[{"path":"%s","name":"Pictures"},{"path":"%s","name":"Mine"}],"active":0,"appearance":"dark","accent":"Blue"}' \
            "$home/Pictures" "$home/Documents" > "$own/state.json"
    fi
    # Another run, or anything else, may have it: its app would be the one that
    # was driven.
    while (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null; do port=$((port + 800)); done
    export AETHER_UI_TEST_PORT=$port
    "$ROOT/tests/fixtures.sh" > /dev/null || { echo "fixture failed"; return 1; }
    local headless=1
    # Most drive the app as shipped; one that says "drives my-explorer" has the
    # sample configuration.
    local run="$ROOT/build/grove"
    grep -q "drives my-explorer" "$ROOT/tests/ui/$name.ae" && run="$ROOT/build/my-explorer"
    if [ "$(uname)" != Darwin ] && grep -q "needs a window up" "$ROOT/tests/ui/$name.ae"; then headless=; fi
    # And a screen of its own: a real key goes to whichever app has the X focus,
    # so on one screen two specs take each other's.
    local screen="" shown="${DISPLAY:-}"
    if [ -z "$headless" ] && [ -n "${GROVE_OWN_SCREENS:-}" ]; then
        Xvfb -displayfd 5 -screen 0 1400x1000x24 5> "$own/display" 2>/dev/null &
        screen=$!
        for _ in $(seq 1 100); do [ -s "$own/display" ] && break; sleep 0.1; done
        if [ ! -s "$own/display" ]; then echo "   no screen for it"; kill "$screen"; return 1; fi
        shown=":$(cat "$own/display")"
    fi
    # Never the clipboard of whoever is at the machine, window or not.
    HOME="$home" EXPLORER_START="$start" DISPLAY="$shown" AETHER_UI_HEADLESS="$headless" \
        AETHER_UI_TEST_CLIPBOARD=1 "$run" > "$ROOT/build/.spec_$name.log" 2>&1 &
    app=$!
    # Wait for the driver to say it is listening, and no longer.
    for _ in $(seq 1 300); do
        if grep -q "AetherUIDriver: listening" "$ROOT/build/.spec_$name.log" 2>/dev/null; then
            up=1; break
        fi
        sleep 0.1
    done
    if [ "$up" != 1 ]; then
        echo "   the app never opened its test port"
        sed 's/^/   | /' "$ROOT/build/.spec_$name.log"
        kill "$app" $screen 2>/dev/null
        return 1
    fi
    (cd "$ROOT/tests/ui" && ae run "$spec")
    rc=$?
    kill "$app" 2>/dev/null
    wait "$app" 2>/dev/null
    if [ -n "$screen" ]; then kill "$screen"; wait "$screen" 2>/dev/null; fi
    return $rc
}

# Run every spec of a kind, JOBS at a time, and print them in order.
run_kind() {   # unit | ui
    local kind="$1" names=() pids=() i=0 spec name n
    local most="$JOBS"
    [ "$kind" = ui ] && most="$UI_JOBS"
    for spec in "$ROOT/tests/$kind"/spec_*.ae; do
        name="$(basename "$spec" .ae)"
        case "$name" in *"$ONLY"*) ;; *) continue ;; esac
        while [ "$(jobs -rp | wc -l)" -ge "$most" ]; do sleep 0.1; done
        "${kind}_one" "$spec" "$name" "$i" > "$WORK/$kind.$name.out" 2>&1 &
        pids+=($!); names+=("$name"); i=$((i + 1))
    done
    n=$i
    for ((i = 0; i < n; i++)); do
        wait "${pids[$i]}"; rc=$?
        printf '── %-5s %s\n' "$kind" "${names[$i]}"
        cat "$WORK/$kind.${names[$i]}.out"
        if [ $rc -ne 0 ]; then
            fails=$((fails + 1))
            printf '   FAILED %s\n' "${names[$i]}"
        fi
    done
}

run_unit() {
    case spec_copying in *"$ONLY"*) second_volume ;; esac
    run_kind unit
}

run_ui() {
    # What the app is made of besides app/: the toolkit moves with its pin.
    local TOOLKIT=("$ROOT/ext/aether-ui/ui" "$ROOT/ext/aether-ui/vg" "$ROOT/ext/aether-ui/backend")
    # Build when the binary is missing OR any source is newer than it.
    # Only checking for its existence meant a changed app was tested as
    # the binary that was already there — green for the wrong reason.
    if [ ! -x "$ROOT/build/grove" ] ||
       [ -n "$(find "$ROOT/app" "${TOOLKIT[@]}" -type f -newer "$ROOT/build/grove")" ]; then
        echo "── ui    building"
        "$ROOT/build.sh" || { echo "build failed"; fails=$((fails + 1)); return 1; }
    fi
    # And the sample configuration, when a spec that drives it is to run.
    local spec
    for spec in $(grep -l "drives my-explorer" "$ROOT"/tests/ui/spec_*.ae); do
        case "$(basename "$spec" .ae)" in *"$ONLY"*) ;; *) continue ;; esac
        [ -x "$ROOT/build/my-explorer" ] &&
            [ -z "$(find "$ROOT/app" "${TOOLKIT[@]}" "$ROOT/my-explorer.ae" -type f -newer "$ROOT/build/my-explorer")" ] && break
        "$ROOT/build.sh" "$ROOT/my-explorer.ae" || { echo "build failed"; fails=$((fails + 1)); return 1; }
        break
    done
    run_kind ui
}

case "$WHAT" in
    unit) run_unit ;;
    ui)   run_ui ;;
    all)  run_unit; run_ui ;;
    *)    echo "usage: ./run_tests.sh [unit|ui|all] [name]" >&2; exit 2 ;;
esac

if [ "$fails" -gt 0 ]; then
    echo
    echo "$fails suite(s) failed"
    exit 1
fi
echo
echo "all green"
