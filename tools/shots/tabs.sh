#!/usr/bin/env bash
# tools/shots/tabs.sh — set the window up for shots/tabs.png.
#
# Run by tools/shot.sh with the driver's port as $1. Opens a few tabs on
# the fixture's folders — the way a day of browsing looks — pins one, and
# leaves the strip showing a pin and an ordinary tab side by side.
#
# The folder cells are found IN THE GRID, not by text alone: the sidebar
# has a "Documents" of its own, and clicking that would go there rather
# than open a tab.
set -u
PORT="${1:?usage: tabs.sh <port>}"
B="http://127.0.0.1:$PORT"

key() { curl -s -X POST "$B/window/key?combo=$1" > /dev/null; sleep 0.7; }

# Cmd-click a folder cell in the grid: a tab behind the one being looked at.
cmd_click() {
    curl -s "$B/widgets" | python3 -c "
import json, sys, urllib.request
port, name = int(sys.argv[1]), sys.argv[2]
ws = json.load(urllib.request.urlopen('http://127.0.0.1:%s/widgets' % port))
grid = [w for w in ws if w.get('role') == 'grid']
if not grid:
    sys.exit(0)
g = grid[0]
cells = [w for w in ws
         if w.get('text') == name and g['x'] <= w['x'] <= g['x'] + g['w']]
if not cells:
    sys.exit(0)
req = urllib.request.Request(
    'http://127.0.0.1:%d/widget/%d/click?mods=8' % (port, cells[0]['id']),
    method='POST')
urllib.request.urlopen(req)
" "$PORT" "$1" > /dev/null
    sleep 0.7
}

# Activate a menu bar item by its label.
menu_item() {
    curl -s "$B/menus" | python3 -c "
import json, sys, urllib.parse, urllib.request
port, label = int(sys.argv[1]), sys.argv[2]
menus = json.load(urllib.request.urlopen('http://127.0.0.1:%s/menus' % port))
for m in menus:
    if label in (m.get('items') or []):
        q = urllib.parse.quote(label)
        urllib.request.urlopen(urllib.request.Request(
            'http://127.0.0.1:%d/menu/%d/activate?label=%s'
            % (port, m['handle'], q), method='POST'))
        break
" "$PORT" "$1" > /dev/null
    sleep 0.7
}

# A second tab on the folder being looked at, then two more behind it.
key 'Cmd%2BT'
cmd_click Documents
cmd_click Pictures

# Go to the first tab and pin it, so the strip shows a pin and the marks
# that come with it.
key 'Cmd%2B1'
menu_item 'Pin Tab'

# Let the listings land.
sleep 1.5