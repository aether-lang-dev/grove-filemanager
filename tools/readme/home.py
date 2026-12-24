#!/usr/bin/env python3
"""The made-up home folder the README's pictures are of.

    home.py DIR PICTURES     PICTURES is a folder of .jpg (hills.py makes one)

Nobody's real files. The big ones are sparse, so they take no room.
"""
import os, sys, time, shutil, zipfile
D, PICS = sys.argv[1], sys.argv[2]
NOW = time.time(); DAY = 86400

def put(path, body="", size=0, days=1.0):
    p = os.path.join(D, path); os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(body.encode())
        if size: f.truncate(int(size))
    os.utime(p, (NOW - days * DAY,) * 2)

K, M, G = 1024, 1048576, 1073741824
for d in ("Desktop", "Documents", "Downloads", "Music", "Pictures", "Projects", "Backup"): os.makedirs(os.path.join(D, d))
trip = os.path.join(D, "Pictures", "Lakes in October"); os.makedirs(trip)
for i, n in enumerate(sorted(x for x in os.listdir(PICS) if x.endswith(".jpg"))):
    shutil.copy(os.path.join(PICS, n), trip); os.utime(os.path.join(trip, n), (NOW - (70 - i * .3) * DAY,) * 2)

W = "Projects/weather-station/"
put(W + "README.md", """# Weather station

Wind, rain and temperature from the roof of the shed, every minute, to a page anybody in the village can read.

## Running it

1. Plug the receiver in
2. `python3 station.py --port /dev/ttyUSB0`
3. Open `http://shed.local:8080`

## Still to do

- [x] Rain gauge that does not count spiders
- [x] Wind direction, as a rose
- [ ] Frost warning by half past eight

| Sensor | Every | Good to |
|---|---|---|
| Temperature | 60 s | 0.2 °C |
| Wind | 5 s | 0.5 m/s |
| Rain | tip | 0.28 mm |

> If the wind reads zero for a day, go and look for the bird's nest.
""", days=.05)
OLD = '''import time
from sensors import read_all

INTERVAL = 60

def average(values):
    return sum(values) / len(values)

def main():
    while True:
        reading = read_all()
        print(reading)
        time.sleep(INTERVAL)

main()
'''
NEW = '''import time
from sensors import read_all
from store import save

INTERVAL = 60

def average(values):
    if not values:
        return None
    return sum(values) / len(values)

def main():
    while True:
        reading = read_all()
        save(reading)
        time.sleep(INTERVAL)

if __name__ == "__main__":
    main()
'''
put(W + "station.py", NEW, days=.1); put(W + "station.old.py", OLD, days=9)
put(W + "sensors.py", "def read_all():\n    return {}\n", 4 * K, .8)
put(W + "store.py", "import sqlite3\n", 2.6 * K, 1.2)
put(W + "readings.csv", "time,temp,wind,rain\n", 8.4 * M, .01)
put(W + "readings.db", "", 61 * M, .01)
put(W + "station.log", "started\n", 730 * K, .02)
put(W + "enclosure.stl", "", 3.1 * M, 40); put(W + "wiring.svg", "<svg/>", 48 * K, 38)
put(W + "parts.xlsx", "", 22 * K, 45); put(W + "LICENSE", "MIT\n", 1 * K, 60)
put(W + "docs/calibration.md", "# Calibration\n", 5 * K, 20); put(W + "docs/siting.md", "# Siting\n", 3 * K, 21)
put(W + "tests/test_store.py", "", 2 * K, 3); put(W + "web/index.html", "", 9 * K, 2); put(W + "web/rose.js", "", 14 * K, 2)

for i in range(1, 13): put(f"Documents/Minutes/Allotment minutes {i}.docx", "", (18 + i) * K, 370 - i * 30)
put("Documents/Budget 2026.xlsx", "", 88 * K, 4); put("Documents/Passport scan.pdf", "", 2.2 * M, 300)
put("Documents/Letter to the council.md", "# Dear Sir or Madam\n", days=6); put("Documents/Recipes.txt", "Parkin\n", 12 * K, 15)
for i in range(1, 11): put(f"Music/Winter Hill/{i:02d} Track.flac", "", (22 + i * 3) * M, 200)
for i in range(1, 8): put(f"Music/Low Tide/{i:02d} Track.flac", "", (30 + i * 2) * M, 150)
put("Downloads/debian-13.2-arm64.iso", "", 3.6 * G, 12); put("Downloads/tide-tables.pdf", "", 4 * M, 3)
put("Downloads/fonts.zip", "", 38 * M, 25); put("Downloads/interview.wav", "", 640 * M, 8)
for i, s in enumerate((2.1, 1.4, .9, .5)): put(f"Pictures/Video/Ridge walk {i+1}.mov", "", s * G, 68)
for i in range(1, 9): put(f"Pictures/Raw/DSC_{4100+i*7}.nef", "", (44 + i) * M, 68)
put("Backup/station-2026-11.tar", "", 1.1 * G, 30); put("Backup/station-2026-12.tar", "", 1.3 * G, 2)

# The other side of a synchronise: some the same, some older, some not there.
B = "Backup/weather-station/"
for f in ("README.md", "station.py", "sensors.py", "parts.xlsx", "LICENSE", "wiring.svg", "docs/calibration.md"):
    q = os.path.join(D, B + f); os.makedirs(os.path.dirname(q), exist_ok=True); shutil.copy2(os.path.join(D, W + f), q)
put(B + "station.py", OLD, days=9); put(B + "README.md", "# Weather station\n", days=12); put(B + "notes from the shed.txt", "The ladder is behind the door.\n", days=5)
