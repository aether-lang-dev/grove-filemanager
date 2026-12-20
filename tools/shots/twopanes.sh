#!/usr/bin/env bash
# tools/shots/twopanes.sh — set the window up for shots/twopanes.png.
#
# Run by tools/shot.sh with the driver's port as $1. Splits the window and
# sends the right pane somewhere of its own, so the picture shows two
# panes on two folders rather than the same folder twice.
set -u
PORT="${1:?usage: twopanes.sh <port>}"
B="http://127.0.0.1:$PORT"

curl -s -X POST "$B/window/key?combo=Cmd%2Bbackslash" > /dev/null
sleep 0.8

# Double-click a folder in the RIGHT grid: the second pane goes into it.
curl -s "$B/widgets" | python3 -c "
import json, sys, urllib.request
port = int(sys.argv[1])
ws = json.load(urllib.request.urlopen('http://127.0.0.1:%d/widgets' % port))
byid = {w['id']: w for w in ws}
grids = []
for g in ws:
    if g.get('role') != 'grid':
        continue
    p = byid.get(g['parent'])
    if p and p['w'] > 100:
        grids.append(g)
grids.sort(key=lambda g: g['x'])
if len(grids) < 2:
    sys.exit(0)
g = grids[1]
cell = [w for w in ws
        if w.get('text') == 'Documents' and g['x'] <= w['x'] <= g['x'] + g['w']
        and g['y'] <= w['y'] <= g['y'] + g['h']]
if not cell:
    sys.exit(0)
urllib.request.urlopen(urllib.request.Request(
    'http://127.0.0.1:%d/widget/%d/double_click' % (port, cell[0]['id']),
    method='POST'))
" "$PORT" > /dev/null

sleep 1.2