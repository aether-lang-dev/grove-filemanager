#!/usr/bin/env bash
# tests/fixtures.sh — the folders the specs drive, built fresh every run.
#
#   tests/fixtures.sh            build the small one into /tmp/grove-fixture
#   tests/fixtures.sh big        build a folder of 100,000 files as well
#   GROVE_FIXTURE=/some/dir tests/fixtures.sh
#
# Everything here is made under a temporary directory and removed at the
# end of the run: no spec reads or changes the real home folder, the trash
# or the app's settings.
#
# The SMALL one is deliberately small. The details view is virtualised —
# it builds the twenty-odd rows on screen and no others — so a spec that
# wants to read a row back has to be able to see it without scrolling. The
# awkward cases are all in it anyway: names that sort differently by hand
# and by machine, hidden files, a symlink, an empty folder, a folder with
# spaces in its name, a very long name, and an emoji.
#
# The BIG one is for the performance specs: a folder of 100,000 files,
# whose first rows must be up in under a hundred milliseconds.
set -eu

DIR="${GROVE_FIXTURE:-/tmp/grove-fixture}"
BIG="${GROVE_BIG:-/tmp/grove-big}"

rm -rf "$DIR"
mkdir -p "$DIR/Documents" "$DIR/Pictures" "$DIR/Empty Folder" "$DIR/with spaces"

python3 - "$DIR" <<'PY'
import os, sys
d = sys.argv[1]

def w(name, body=""):
    with open(os.path.join(d, name), "w", encoding="utf-8", newline="\n") as f:
        f.write(body)

# Kinds, so the Kind column and the colour rules have something to say.
w("README.md", "# Fixture\n\nA folder for the specs.\n")
w("notes.txt", "hello")
w("archive.tar.gz", "")
w("data.log", "2024-01-01 something\n")
w("backup.tmp", "")
w("config.json", "{}")
w("app.py", "print(1)")
w(".gitignore", "")
w(".hidden", "")
os.symlink("README.md", os.path.join(d, "link-to-readme"))

# Names that sort differently by hand and by machine: file2 before file10.
w("file1.txt")
w("file2.txt")
w("file10.txt")

# Sizes, so the Size column is not all zeros.
for i in range(3):
    with open(os.path.join(d, "blob%d.bin" % i), "wb") as f:
        f.write(os.urandom(1024 * (i + 1) * 37))

# A very long name, and one with an emoji in it.
w("x" * 120 + ".txt")
w("café ☕.txt")

# Subfolders with content of their own.
w(os.path.join("Documents", "letter.txt"), "dear")

# Real pictures, so the gallery has something genuine to thumbnail. A
# minimal PNG written by hand — no imaging library on a build box — one
# solid colour each, so two of them are tellable apart at a glance.
def png(path, w, h, rgb):
    import struct, zlib
    raw = b""
    for y in range(h):
        raw += b"\x00" + bytes(rgb) * w
    def chunk(t, d):
        return (struct.pack(">I", len(d)) + t + d +
                struct.pack(">I", zlib.crc32(t + d) & 0xffffffff))
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    with open(os.path.join(d, path), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) +
                chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))

png("photo.png", 64, 64, (200, 60, 60))
png(os.path.join("Pictures", "holiday.png"), 64, 64, (60, 90, 200))
PY

if [ "${1:-}" = "big" ]; then
    rm -rf "$BIG"
    mkdir -p "$BIG"
    python3 - "$BIG" <<'PY'
import os, sys
d = sys.argv[1]
for i in range(100000):
    open(os.path.join(d, "file_%06d.txt" % i), "w").close()
    if i % 50 == 0:
        open(os.path.join(d, "data_%06d.log" % i), "w").close()
PY
    echo "$BIG"
fi

echo "$DIR"