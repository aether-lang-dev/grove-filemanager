#!/usr/bin/env bash
# The theme editor, over the window wearing what it chose.
B="http://127.0.0.1:$1"
press() {
    id=$(curl -s "$B/widgets" | python3 -c "
import json,sys
print([w['id'] for w in json.load(sys.stdin) if w.get('type')=='button' and w.get('text')=='$1'][-1])")
    curl -s -X POST "$B/widget/$id/click" > /dev/null; sleep 0.5
}
m=$(curl -s "$B/menus" | python3 -c "
import json,sys
print(next(m['handle'] for m in json.load(sys.stdin) if 'Theme…' in m['items'] and '   Dark' in m['items']))")
curl -s -X POST "$B/menu/$m/activate?label=Theme%E2%80%A6" > /dev/null; sleep 1
press "${GROVE_SHOT_THEME:-Paper}"
