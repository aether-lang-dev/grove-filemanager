#!/usr/bin/env bash
# run_tests.sh — everything, green before every commit.
#
#   ./run_tests.sh          unit specs, then the AetherUIDriver specs
#   ./run_tests.sh unit     only the window-less specs
#   ./run_tests.sh ui       only the driver specs
#
# The unit specs are plain Aether programs over std.spec: they build their
# own folders under a temporary directory and never read or change the real
# home folder, the trash or the app's settings.
#
# The UI specs drive the real, running app over its HTTP test server, built
# with the driver armed and started with AETHER_UI_TEST_PORT and
# AETHER_UI_HEADLESS=1.
set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
export AETHER_LIB_DIR="$ROOT/app:$ROOT/tests/lib:$ROOT/ext/aether-ui/tests/lib:$ROOT/ext/aether-ui"
WHAT="${1:-all}"
fails=0

run_unit() {
    for spec in "$ROOT"/tests/unit/spec_*.ae; do
        [ -e "$spec" ] || continue
        name="$(basename "$spec" .ae)"
        printf '── unit  %s\n' "$name"
        if ! (cd "$ROOT/tests/unit" && ae run "$spec"); then
            fails=$((fails + 1))
            printf '   FAILED %s\n' "$name"
        fi
    done
}

run_ui() {
    if [ ! -x "$ROOT/build/grove" ]; then
        echo "── ui    build/grove is missing; building"
        "$ROOT/build.sh" || { echo "build failed"; return 1; }
    fi
    # The fixture the UI specs drive, built fresh: no spec reads or changes
    # the real home folder, the trash or the app's settings.
    export GROVE_FIXTURE="${GROVE_FIXTURE:-/tmp/grove-fixture}"
    "$ROOT/tests/fixtures.sh" > /dev/null || { echo "fixture failed"; return 1; }
    for spec in "$ROOT"/tests/ui/spec_*.ae; do
        [ -e "$spec" ] || continue
        name="$(basename "$spec" .ae)"
        printf '── ui    %s\n' "$name"
        port=$((9400 + RANDOM % 200))
        AETHER_UI_TEST_PORT=$port AETHER_UI_HEADLESS=1 \
            EXPLORER_START="$GROVE_FIXTURE" \
            "$ROOT/build/grove" > "$ROOT/build/.spec_$name.log" 2>&1 &
        app=$!
        # Wait for the driver to say it is listening, and no longer.
        up=0
        for _ in $(seq 1 100); do
            if grep -q "AetherUIDriver: listening" "$ROOT/build/.spec_$name.log" 2>/dev/null; then
                up=1; break
            fi
            sleep 0.1
        done
        if [ "$up" != 1 ]; then
            echo "   FAILED $name (the app never opened its test port)"
            sed 's/^/   | /' "$ROOT/build/.spec_$name.log"
            kill "$app" 2>/dev/null
            fails=$((fails + 1))
            continue
        fi
        if ! (cd "$ROOT/tests/ui" && AETHER_UI_TEST_PORT=$port ae run "$spec"); then
            fails=$((fails + 1))
            printf '   FAILED %s\n' "$name"
        fi
        kill "$app" 2>/dev/null
        wait "$app" 2>/dev/null
    done
}

case "$WHAT" in
    unit) run_unit ;;
    ui)   run_ui ;;
    all)  run_unit; run_ui ;;
    *)    echo "usage: ./run_tests.sh [unit|ui|all]" >&2; exit 2 ;;
esac

if [ "$fails" -gt 0 ]; then
    echo
    echo "$fails suite(s) failed"
    exit 1
fi
echo
echo "all green"