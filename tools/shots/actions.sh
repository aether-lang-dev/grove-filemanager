#!/usr/bin/env bash
# tools/shots/actions.sh — set the window up for shots/actions.png.
#
# Run by tools/shot.sh with the driver's port as $1. Clicks a file in the
# grid, so the picture is taken with something selected — the state the
# Actions menu refills on, and the info strip reading the selection.
#
# The menu itself is drawn by the OS and no window picture carries it;
# what it holds, in every state, is the five driver cases in
# tests/ui/spec_actions.ae.
#
# The folder is the fixture tests/fixtures.sh builds:
#
#   tests/fixtures.sh && tools/shot.sh actions EXPLORER_START=/tmp/grove-fixture
set -u
PORT="${1:?usage: actions.sh <port>}"
B="http://127.0.0.1:$PORT"

# The grid cell showing the file's name, and a click on it. The cell is
# found by its text inside the grid's own rectangle: the sidebar and the
# strip carry folder names too, at the same x the grid starts at.
curl -s "$B/widgets" | python3 -c "
import json, sys, urllib.request
port = int(sys.argv[1])
widgets = json.load(urllib.request.urlopen('http://127.0.0.1:%d/widgets' % port))
grids = [w for w in widgets if w.get('role') == 'grid' and (w.get('w') or 0) >= 100]
grid = max(grids, key=lambda w: (w.get('w') or 0) * (w.get('h') or 0))
gx, gy, gw, gh = grid['x'], grid['y'], grid['w'], grid['h']
for w in widgets:
    if w.get('text') != 'README.md':
        continue
    x, y = w.get('x') or -1, w.get('y') or -1
    if gx <= x <= gx + gw and gy <= y <= gy + gh:
        urllib.request.urlopen(urllib.request.Request(
            'http://127.0.0.1:%d/widget/%d/click' % (port, w['id']), method='POST'))
        break
" "$PORT" > /dev/null

# The menu refills on its tick; let it, and let the row paint.
sleep 1