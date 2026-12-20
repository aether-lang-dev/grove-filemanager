#!/usr/bin/env bash
# tools/shots/tabname.sh — set the window up for shots/tabname.png.
#
# Run by tools/shot.sh with the driver's port as $1. Opens the name row by
# asking to rename the tab, so the picture shows the row a tab's name is
# typed into — the one row both "Rename Tab…" and "Save these tabs as a
# Set…" use.
set -u
PORT="${1:?usage: tabname.sh <port>}"
B="http://127.0.0.1:$PORT"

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
" "$PORT" "Rename Tab…" > /dev/null

sleep 1