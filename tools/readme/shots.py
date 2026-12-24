#!/usr/bin/env python3
"""Takes the README's pictures: docs/*.png, of build/grove.

    ./build.sh && python3 tools/readme/shots.py HOME PICTURES [name ...]

"rename" and "compare" are sheets, which a Mac's /screenshot leaves out: take
those on Linux, under xvfb-run, where the whole screen is the picture. The rest
are a Mac's.

HOME is made afresh by home.py, outside any real one. The red strip the
toolkit puts over a window that a test is driving is cut off the top.
"""
import json, os, shutil, struct, subprocess, sys, time, urllib.parse as q, urllib.request as u, zlib
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HOME, PICS, WANT = os.path.realpath(sys.argv[1]), sys.argv[2], sys.argv[3:]
PORT = 9688; W = f"http://127.0.0.1:{PORT}"; STRIP = 36
X = sys.platform.startswith("linux"); X_SIZE = {"rename": "760x520+0+0", "compare": "1200x680+0+0"}

def post(p):
    try: return u.urlopen(u.Request(W + p, method="POST"), timeout=20).read()
    except Exception: return None
def get(p): return json.loads(u.urlopen(W + p, timeout=20).read())
def seen(t, ty=None, starts=False):
    return [w for w in get("/widgets") if w["w"] > 0 and (ty is None or w["type"] == ty)
            and (w.get("text") == t or starts and str(w.get("text", "")).startswith(t))]
def until(t, starts=False, n=60):
    for _ in range(n):
        if seen(t, starts=starts): return
        time.sleep(.1)
    raise SystemExit(f"never saw {t!r}")
def menu(label):
    for m in get("/menus"):
        for it in m["items"]:
            if it == label or it.startswith(label + "  "):
                post(f"/menu/{m['handle']}/activate?label={q.quote(it)}"); time.sleep(.5); return
    raise SystemExit(f"no menu item {label!r}")
def press(t, starts=False): post(f"/widget/{seen(t, 'button', starts)[-1]['id']}/click"); time.sleep(.5)
def pick(t, mods=""): post(f"/widget/{max((w for w in seen(t) if w['x'] > 225), key=lambda w: w['id'])['id']}/click" + (f"?mods={mods}" if mods else "")); time.sleep(.4)
def field(hint, v): post(f"/widget/{[w for w in get('/widgets') if w.get('placeholder') == hint and w['w'] > 0][-1]['id']}/set_text?v={q.quote(v)}"); time.sleep(.6)

def cut(png, rows):
    """The same PNG without its first rows."""
    i, idat, head = 8, b"", None
    while i < len(png):
        n, = struct.unpack(">I", png[i:i+4]); kind = png[i+4:i+8]; body = png[i+8:i+8+n]; i += 12 + n
        if kind == b"IHDR": head = body
        if kind == b"IDAT": idat += body
    w, h, depth, colour = struct.unpack(">IIBB", head[:10]); bpp = {2: 3, 6: 4}[colour] * depth // 8
    raw = zlib.decompress(idat); stride = w * bpp; prev = bytearray(stride); out = []
    for y in range(h):
        f = raw[y*(stride+1)]; line = bytearray(raw[y*(stride+1)+1:(y+1)*(stride+1)])
        for x in range(stride):
            a = line[x-bpp] if x >= bpp else 0; b = prev[x]; c = prev[x-bpp] if x >= bpp else 0
            if f == 1: line[x] = line[x] + a & 255
            elif f == 2: line[x] = line[x] + b & 255
            elif f == 3: line[x] = line[x] + (a + b >> 1) & 255
            elif f == 4:
                p = a + b - c; pa, pb, pc = abs(p-a), abs(p-b), abs(p-c)
                line[x] = line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c) & 255
        prev = line
        if y >= rows: out.append(b"\0" + bytes(line))
    def chunk(k, d): return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">II", w, h - rows) + head[8:]) + chunk(b"IDAT", zlib.compress(b"".join(out), 9)) + chunk(b"IEND", b"")

STATION = HOME + "/Projects/weather-station"; TRIP = HOME + "/Pictures/Lakes in October"
def tab(p): return {"path": p, "name": os.path.basename(p), "pinned": 0, "locked": 0, "frozen": 0}
def state(tabs, active=0, dark=False, **more):
    s = {"tabs": [tab(p) for p in tabs], "active": active, "appearance": "dark" if dark else "light", "accent": "",
         "tags": [STATION + "/README.md", "docs", STATION + "/station.py", "today", STATION + "/readings.db", "data",
                  STATION + "/readings.csv", "data"]}
    s["bookmarks"] = ["Weather station", STATION, "Lakes in October", TRIP, "Minutes", HOME + "/Documents/Minutes"]
    s["columns"] = ["name:270:1", "size:80:1", "kind:80:1", "modified:120:1", "tags:110:1", "extension:80:0", "permissions:110:0"]
    s.update(more); return s

def into(name):
    pick(name); post("/window/key?combo=Return"); time.sleep(.8)
def main_():
    pick("README.md"); menu("Preview"); time.sleep(1)
def pictures():
    menu("Gallery"); time.sleep(1); menu("Gallery: next size"); time.sleep(3)
def disk(): menu("Disk Map"); time.sleep(4)
def copying():
    menu("Split Panes"); time.sleep(.8); menu("Up one folder"); time.sleep(.6); into("Backup")
    post(f"/widget/{min(seen('debian-13.2-arm64.iso'), key=lambda w: w['x'])['id']}/click"); time.sleep(.4)
    menu("Copy to Other Pane"); time.sleep(.25); menu("Pause or resume the job"); time.sleep(.6)
    post(f"/widget/{min(seen('interview.wav'), key=lambda w: w['x'])['id']}/click"); time.sleep(.4)
    menu("Copy to Other Pane"); time.sleep(.6)
def rename():
    menu("Select all"); menu("Rename many…"); until("0 of 12", True); field("{name}{ext}", "Lakes 2026 - {name}{ext}"); time.sleep(.8)
def compare():
    pick("station.old.py"); w = max((w for w in seen("station.py") if w["x"] > 225), key=lambda w: w["id"])
    post(f"/widget/{w['id']}/click?mods=8"); time.sleep(.4); menu("Compare two files…"); until("Difference 1", True); time.sleep(.5)

SHOTS = {
    "grove": (state([STATION, HOME + "/Documents", TRIP]), main_),
    "pictures": (state([TRIP], dark=True), pictures),
    "disk-map": (state([HOME]), disk),
    "copying": (state([HOME + "/Downloads"]), copying),
    "rename": (state([TRIP]), rename),
    "compare": (state([STATION]), compare),
}
os.makedirs(ROOT + "/docs", exist_ok=True)
for name in WANT or [n for n in SHOTS if (n in ("rename", "compare")) == X]:
    st, act = SHOTS[name]
    shutil.rmtree(HOME, ignore_errors=True)
    subprocess.run([sys.executable, os.path.dirname(os.path.abspath(__file__)) + "/home.py", HOME, PICS], check=True)
    sf = HOME + ".state.json"; json.dump(st, open(sf, "w"))
    env = dict(os.environ, HOME=HOME, GROVE_STATE=sf, AETHER_UI_HEADLESS="" if X else "1", AETHER_UI_TEST_PORT=str(PORT)); env.pop("EXPLORER_START", None)
    app = subprocess.Popen([ROOT + "/build/grove"], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for _ in range(80):
            try: get("/widgets"); break
            except Exception: time.sleep(.25)
        time.sleep(1.5); act()
        if X: subprocess.run(["import", "-window", "root", "-crop", X_SIZE[name], "+repage", "-depth", "8", f"PNG24:{ROOT}/docs/{name}.png"], check=True)
        else: open(f"{ROOT}/docs/{name}.png", "wb").write(cut(u.urlopen(W + "/screenshot").read(), STRIP))
        print(f"docs/{name}.png")
    except (SystemExit, Exception) as e: print(name, "FAILED:", repr(e))
    finally: app.terminate(); app.wait()
shutil.rmtree(HOME, ignore_errors=True)
for x in ("", ".prev"):
    if os.path.exists(HOME + ".state.json" + x): os.remove(HOME + ".state.json" + x)
