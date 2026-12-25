#!/usr/bin/env python3
"""real_drag_x11.py GROVE OTHER: files dragged out of Grove's window by a real
X11 pointer (XTEST) and let go on another program's (aether-ui's dragout_demo,
which says what it was given); then out of the window and back onto a folder of
Grove's own, which moves them. The specs' driver only writes a drag down, so
this is what says that one happens. Run by tests/real_drag.sh, on a screen of
its own. Exit 0 pass, 1 fail, 77 skipped (no libXtst)."""
import ctypes, json, os, shutil, subprocess, sys, tempfile, time, urllib.request as url

GROVE, OTHER = sys.argv[1], sys.argv[2]
PORT, OTHER_PORT = 9871, 9872
try:
    X, T = ctypes.CDLL("libX11.so.6"), ctypes.CDLL("libXtst.so.6")
except OSError:
    print("  SKIP no libXtst"); sys.exit(77)
X.XOpenDisplay.restype = ctypes.c_void_p
X.XDefaultRootWindow.restype = ctypes.c_ulong
X.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong] + [ctypes.c_void_p] * 4
d = ctypes.c_void_p(X.XOpenDisplay(None))
if not d.value:
    print("  SKIP no X display"); sys.exit(77)
now = ctypes.c_ulong(0)
CTRL = X.XKeysymToKeycode(d, ctypes.c_ulong(0xFFE3))

def move(x, y): T.XTestFakeMotionEvent(d, -1, int(x), int(y), now); X.XSync(d, 0); time.sleep(0.03)
def button(down): T.XTestFakeButtonEvent(d, 1, down, now); X.XSync(d, 0); time.sleep(0.05)
def key(k, down): T.XTestFakeKeyEvent(d, k, down, now); X.XSync(d, 0); time.sleep(0.05)

def ask(port, path):
    return url.urlopen(f"http://127.0.0.1:{port}{path}", timeout=5).read().decode()
def widgets(port): return json.loads(ask(port, "/widgets"))

def windows():
    """The root's children that show: id -> (x, y, w, h). There is no window manager."""
    r, p, n = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.c_uint()
    kids = ctypes.POINTER(ctypes.c_ulong)()
    X.XQueryTree(d, X.XDefaultRootWindow(d), ctypes.byref(r), ctypes.byref(p), ctypes.byref(kids), ctypes.byref(n))
    out = {}
    for i in range(n.value):
        x, y = ctypes.c_int(), ctypes.c_int()
        w, h, b, dep = (ctypes.c_uint() for _ in range(4))
        X.XGetGeometry(d, ctypes.c_ulong(kids[i]), ctypes.byref(r), ctypes.byref(x), ctypes.byref(y),
                       ctypes.byref(w), ctypes.byref(h), ctypes.byref(b), ctypes.byref(dep))
        if w.value > 100 and h.value > 100: out[kids[i]] = (x.value, y.value, w.value, h.value)
    return out

def start(cmd, port, **env):
    app = subprocess.Popen(cmd, env=dict(os.environ, AETHER_UI_TEST_PORT=str(port), **env),
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(80):
        try: ask(port, "/widgets"); break
        except OSError: time.sleep(0.25)
    time.sleep(1.5)
    return app

def cell(name):
    """Where a name is in Grove's listing, on the screen; Grove is at 0, 0."""
    w = [w for w in widgets(PORT) if w.get("text") == name and w["x"] > 220 and w["w"] > 0][-1]
    return w["x"] + 20, w["y"] + w["h"] / 2

def carry(*stops):
    move(*stops[0]); button(1)
    for a, b in zip(stops, stops[1:]):
        for i in range(1, 21): move(a[0] + (b[0] - a[0]) * i / 20, a[1] + (b[1] - a[1]) * i / 20)
    time.sleep(0.4); button(0); time.sleep(1)

home = tempfile.mkdtemp(prefix="grove-drag-")
at = lambda n: os.path.join(home, "files", n)
os.makedirs(at("Folder"))
for n in ("one.txt", "two.txt", "three.txt"): open(at(n), "w").write(n)
bad, apps = [], []
try:
    apps.append(start([GROVE], PORT, EXPLORER_START=at("")[:-1], HOME=home, GROVE_STATE=home + "/state.json",
                      GROVE_TRASH=home + "/trash", AETHER_UI_TEST_CLIPBOARD="1"))
    mine = windows()
    apps.append(start([OTHER], OTHER_PORT, DRAGOUT_DIR=home))
    their = next(w for w in windows() if w not in mine)
    edge = max(x + w for x, y, w, h in mine.values())
    X.XMoveWindow(d, ctypes.c_ulong(their), edge + 40, 100); X.XSync(d, 0); time.sleep(0.5)
    target = (edge + 40 + 170, 100 + 300)
    said = lambda: next((w["text"] for w in widgets(OTHER_PORT) if str(w.get("text")).startswith("dropped:")), "")

    carry(cell("one.txt"), target)
    if said() != f"dropped: 1, {at('one.txt')}": bad.append(f"one file on another program: {said()!r}")
    if not os.path.exists(at("one.txt")): bad.append("the file went from where it was")

    move(*cell("one.txt")); button(1); button(0)
    key(CTRL, 1); move(*cell("two.txt")); button(1); button(0); key(CTRL, 0); time.sleep(0.3)
    carry(cell("two.txt"), target)
    if not said().startswith("dropped: 2, "): bad.append(f"two selected, one of them dragged: {said()!r}")

    move(*cell("three.txt")); button(1); button(0); time.sleep(0.3)
    carry(cell("three.txt"), target, cell("Folder"))
    time.sleep(1)
    if not os.path.exists(at("Folder/three.txt")): bad.append("out and back onto a folder: it is not in it")
    elif os.path.exists(at("three.txt")): bad.append("out and back onto a folder: it was copied, not moved")
finally:
    for a in apps: a.terminate()
    for a in apps: a.wait()
    shutil.rmtree(home)
for b in bad: print("  FAIL " + b)
if not bad: print("  OK   one file and then two were dragged to another program, and one out and back was moved")
sys.exit(1 if bad else 0)
