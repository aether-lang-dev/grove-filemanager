# GAPS.md — what Aether and aether-ui lack

Every row is a thing the explorer needed and the toolkit could not do. Each
says what was missing, the smallest API that would fix it, and where the
app would call it. None of these is worked around with C; where the app had
to do something else meanwhile, it says so.

Found while building; the list in `PLAN.md` §9 is the starting point, and
each has been checked again against the toolkit as pinned.

## Confirmed missing

### Moving a file to the trash, and restoring it

`std.fs` has `delete`, `unlink`, `remove_tree` and nothing that puts a file
in the recycle bin. On macOS that is an AppKit call (`NSFileManager`'s
`trashItemAtURL:`), on Linux the freedesktop trash spec (a `.TrashInfo`
file beside `~/.Trash`, implementable in Aether over `std.fs`), on Windows
a shell call.

Smallest API: `std.fs.trash(path) -> (int, string)` and
`std.fs.trash_restore(id) -> (string, string)`, or aether-ui's
`ui.trash_paths(paths) -> int`.

Where it would be called: `fsops` — "Move to trash" is the default delete,
and PROMPT.md §11 makes it the safety net every other operation leans on.
Until then the app's delete is a permanent delete behind a confirm, and
`GAPS.md` says so in the status bar when it runs.

### The OS's icon for a file, as image bytes

`file_icon(path)` makes a **widget** carrying the platform's icon
(`NSWorkspace`, the themed GIcon, `SHGetFileInfo`). The details grid is
virtualised: it builds the twenty-odd cells on screen and recycles them, so
a widget per row is not possible. What the grid can take is
`datagrid_cell_picture(g) callback |r, c| -> string`, and that wants PNG,
JPEG, GIF or BMP **bytes in base64**.

There is no way to get from the first to the second.

Smallest API: `ui.file_icon_png(path, size) -> string` (base64), or
`aether_ui_file_icon_png(path, w, h, out_png, out_len)` in the backend
ABI — the icon is already in hand at `aether_ui_file_icon_create`, so this
is a snapshot of a widget that exists.

Where it would be called: `views.details_grid`'s name column, and the
preview pane's information strip. Until then the Name column carries the
name alone and the Kind column says what the file is.

### Dragging files out to other apps

`on_file_drop` takes files in. Nothing sends them out, and there is no
clipboard for file references — `clipboard_write` takes text.

Smallest API: `ui.set_clipboard_files(paths) -> int` and
`ui.clipboard_files() -> ptr` (a list), backed by the platform's file
drop / CFFileDescriptor / `CFHDROP`.

Where it would be called: `fsops` — copy and cut put the selection on the
clipboard for Finder to paste.

### Extended attributes

No `std.fs` call reads or writes xattr, so tags cannot live on the disk
where Finder's tags do. They live in the app's own state file, keyed by
path, and are rewritten by the app's own moves and renames — which means a
tag survives a rename *inside* the app and not outside it.

Smallest API: `std.fs.getxattr(path, name) -> (string, string)` and
`std.fs.setxattr(path, name, value) -> (int, string)`.

### Image decoding beyond what `vg.image` takes

The gallery and the preview need thumbnails of JPEG, WebP and HEIC. What
`image(path)` and `image_from_bytes` decode is whatever the backend's
image loader does; on macOS that is ImageIO, which covers most of them,
but there is no way to ask, and no thumbnail at a size.

Smallest API: `ui.image_thumbnail(path, max_px) -> string` (base64 PNG),
cached by the toolkit with a size cap.

### Reveal in Finder / open with a chosen app

`open_url(path)` opens with the default application only.

Smallest API: `ui.reveal(path) -> int` and `ui.open_with(path, app) -> int`.

### Volume list and mount events

`fs.mounts()` reads the table once. Nothing says a drive arrived or left,
so the sidebar's volumes are read when the window is built and never again.

Smallest API: `fs.watch_mounts(cb)` or a notification on the backend.

### Text encoding for content search

The search's content mode reads bytes: a UTF-8 or ASCII file matches its
text, but a UTF-16 file — or anything else that is not byte-compatible —
matches nothing at all, silently, because the bytes of "hello" in UTF-16
are not the bytes of "hello". FileManagerNet detects a file's encoding and
remembers a manual choice when it is wrong; `std.encoding` is codecs
(hex, base64, csv), not detection, and nothing in `std.fs` says what
encoding a file is in.

Smallest API: `std.encoding.detect(path, sample_len) -> (name, err)`, or
`ui.text_from_bytes(bytes, encoding) -> (string, err)` with the encoding
names the platform's loader already knows.

Where it would be called: `search.content_allowed`, before the match —
decode to UTF-8 once per file, then match. Until then the app searches
bytes and the docs say so.

### A search a person ran cannot be saved

`saved_search(…)` in the config DSL is a saved search, and the Search menu
runs them; but a search run from the bar dies with the window, because the
app has no state file yet to write one into. (The state file is not a gap
in the toolkit — `std.json` writes and reads — it simply does not exist
yet; the polish step builds it.)

Smallest API: none in the toolkit. The fix is the app's own: a state file
under `~/.config/grove`, and a "Save this search" button on the results
banner that appends to it.

### A settings file the app writes is not a gap — but one is

`std.json` writes and reads, so the app's own state (window size, column
widths, the last tabs, tags) is fine. What is missing is nothing; this row
is here to say the app's state is not a gap and must not be mistaken for
one.

## Behaviour that works but not as well as it should

### A split view takes two panes well and a third badly

`splitview("h") { weight(1); pane_a; pane_b; pane_c }` gives the third
pane zero width however wide it asks to be, and a widget made inside a
plain function called from a builder block comes back unattached — a pane
the split view never saw. The workaround the app uses is a split view
inside a split view, and building every pane in the caller's own block.

Repro: the third child of a horizontal split view reads back at `w: 0,
h: 0` from `GET /widgets` while the second takes the whole width.

Smallest API: nothing — this is a layout bug in the split view's pane
distribution, and `examples/split_demo` should grow a three-pane case.

### A filling grid stops at the height of its first rows

`datagrid(0, 0, 0, 0, 0)` is documented to fill the region it is given and
follow the window (`docs/design/data-grid.md`, `examples/gridfill_demo`,
whose spec measures it at several window sizes). Inside the explorer's
split-view pane it does not: the grid's outer zstack takes the pane's whole
688 px and the grid inside it stays at 521 — its header plus the twenty-one
rows it built — however large the window grows, and `datagrid_fit_height`
with any number does not move it.

Repro, on macOS at the pinned toolkit (c1537a4c):

```aether
vstack(0) {
    hstack(6) { height(40); text("toolbar") }
    splitview("h") {
        weight(1)
        vstack(0) { width(220); text("sidebar") }
        pane = vstack(0) {
            g = datagrid(0, 0, 0, 0, 0) { cells() callback |r, c| { return "x" }
                                          headers() callback |c| { return "h" } }
            on_layout(pane) callback |w, h| { datagrid_fit_height(g, h) }
        }
    }
    hstack(8) { height(24); text("status") }
}
```

Read back `GET /widgets`: the zstack is the pane's height, the grid's root
is not, and `POST /window/resize?w=1500&h=900` changes neither. The same
grid in `examples/gridfill_demo` — a split view inside a row, with a
fixed-height box beside it in the pane — fills and follows.

What the app does meanwhile: nothing. The grid shows its rows and scrolls;
in a tall window there is empty space below them. `session.refresh` hands
the grid the pane's measured height on every refresh, which is the
documented way to size one, and it is not enough here.

### Sorting 100,000 rows by a text column runs the general comparator

The composite sort key (`model.composite_key`) covers every switch except
grouping and a key running *down* a column of text, so "Name, descending"
on a huge folder goes through the slower path — 379 ms against 121 ms for
the same folder ascending. Both are on a worker, so neither blocks the
window; the slower one is simply slower.