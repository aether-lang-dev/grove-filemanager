#!/usr/bin/env bash
# real_drag.sh — files dragged out of Grove with a real pointer. Linux with
# Xvfb only: see real_drag_x11.py.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
"$ROOT/build.sh" --if-changed
"$ROOT/build.sh" --if-changed "$ROOT/ext/aether-ui/examples/dragout_demo/dragout_demo.ae"
xvfb-run -a -s "-screen 0 1900x1000x24" python3 tests/real_drag_x11.py build/grove build/dragout_demo
