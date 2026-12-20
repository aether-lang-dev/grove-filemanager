#!/usr/bin/env bash
# tools/shots/palette.sh — set the window up for shots/palette.png.
#
# Run by tools/shot.sh with the driver's port as $1. Opens the command
# palette and narrows it, so the picture shows the list doing its job
# rather than an empty bar.
set -u
PORT="${1:?usage: palette.sh <port>}"
B="http://127.0.0.1:$PORT"

curl -s -X POST "$B/window/key?combo=Cmd%2BShift%2BP" > /dev/null
sleep 0.5

curl -s "$B/widgets" | python3 -c "
import json, sys, urllib.request, urllib.parse
port = int(sys.argv[1])
ws = json.load(urllib.request.urlopen('http://127.0.0.1:%d/widgets' % port))
lab = [w for w in ws if w.get('text') == 'Command']
if not lab:
    sys.exit(0)
bar = lab[0]['parent']
fld = [w for w in ws if w['type'] == 'textfield' and w['parent'] == bar]
if not fld:
    sys.exit(0)
q = urllib.parse.urlencode({'v': 'trash'})
urllib.request.urlopen(urllib.request.Request(
    'http://127.0.0.1:%d/widget/%d/set_text?%s' % (port, fld[0]['id'], q),
    method='POST'))
" "$PORT" > /dev/null

sleep 0.8
