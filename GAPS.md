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

### ~~A search a person ran cannot be saved~~ — closed

`saved_search(…)` in the config DSL is a saved search, and the Search menu
runs them; a search run from the bar used to die with the window. The
results banner now carries **Save search**, which names the search that is
up through the same row a tab is renamed through, writes it to the app's
own state file (`app/appstate`, under `$GROVE_STATE` or
`~/.config/grove/state.json`) beside the tabs and the sets, and offers it
in the Search menu from then on.

The row stays, struck through, only to say what closed it so it is not
re-derived: the state file was never a toolkit gap — `std.json` writes and
reads — and the button was the whole of what was missing.

### A tab strip the toolkit cannot build

`ui.tabs()` is built at window-build time. `tab("…")` is a builder verb
whose `_ctx` the DSL injects, and there is no add, remove, rename,
reorder or set-title — the four externs are `tabs_create`, `tab_add`,
`tabs_selected`, `tabs_count`, `tabs_select` and `tabs_set_on_change`. A
file explorer's tabs change while it runs: opened behind the one you are
looking at, closed, dragged, pinned, renamed.

The driver has `POST /widget/{id}/tab_select?i=N` and the widget JSON
carries `tabSelected` and `tabCount`, so the *index* is drivable; the
collection behind it is not.

Smallest API: `ui.tabs_add(tv, title) -> Widget`, `ui.tabs_remove(tv, i)`,
`ui.tabs_set_title(tv, i, title)` and `ui.tabs_move(tv, from, to)`, with
the same routes on the driver.

Where it would be called: the strip in `app/explorer`. Until then the
strip is a row of `each` re-rendered from the collection, with
`reorderable` over it for the drag — which works, and is one path for a
drag and a command, but is not the toolkit's own tabs.

### The mouse button is not in a click

PROMPT.md §2 asks for middle-click to open a folder in a background tab.
`datagrid_on_click` hands over `|r, c|` and nothing else, `onclick` a
closure with no arguments, and `ui.modifiers()` a bitmask of shift, ctrl,
alt and command. The only callbacks that carry a button are a textarea's
and a canvas's `onpress`, and neither is where a grid row's click lands.

Smallest API: a third argument on the cell and widget click callbacks —
`|r, c, button|` — or mouse buttons in `modifiers()`.

Where it would be called: `views.click_cell`. Until then Cmd/Ctrl-click
does the job, and a folder already open in a tab goes to that tab.

### Right-click menus do nothing on macOS and Windows

`ui.context_menu_item` attaches items to a widget and works on GTK4. The
example says it plainly: "AppKit/Win32 are currently no-op stubs". So a
right-click on the tab strip opens nothing on the platform this app is
built and used on first.

Smallest API: the popover on AppKit (an `NSMenu` at the pointer) and on
Win32 (a `TrackPopupMenu`), as GTK4 has.

Where it would be called: a right-click menu on a tab, which PROMPT.md
§8 wants for every built-in — and, more of it now, the Actions menu, which
is §8's whole surface (the config's conditions over the built-ins) and
which for now lives in the menu bar, because a menu the OS draws is a menu
a right-click cannot stand in for. Until the popover exists the Tab menu
and the × beside each tab carry the tab's actions, the Actions menu
carries the selection's, and the strip has no right-click menu on macOS.

### A menu cannot hold a menu

PROMPT.md §8's language wants submenus — `menu("Open in") { item(...) }`,
the shape every file manager's right-click menu has. The toolkit's menu
surface has no way to put a menu inside a menu: `menu(label)` creates a
top-level menu, `menu_bar_add` attaches it to the bar, and `menu_item` /
`menu_item_command` take a label and a closure — never a menu. The word
"submenu" in the toolkit's own comments means "a menu attached to the
bar", not a nested one. The platforms have the native shape for it
(AppKit's `NSMenuItem.submenu`, GTK4's submenu on a menu item), so what is
missing is the API and its wiring, not the platform; Win32's
`TrackPopupMenu` has no nesting, where the flyout or a second popup at the
pointer would stand in.

Smallest API: `menu_item_menu(parent, child)` — attach a menu handle as a
menu item's child — or the in-block form `submenu(label) { … }` inside a
menu's trailing block. On the driver, the child would list under its own
handle in `GET /menus`, so a spec reaches it the way it reaches any menu.

Where it would be called: the actions DSL, on the next pass over §8's
data. Until then the Actions menu is flat — every action in one list, the
conditions deciding what shows — and a user's own actions sit among the
app's menus by `group_actions`, which moves a command's group rather than
nesting a menu.

### A settings file the app writes is not a gap — but one is

`std.json` writes and reads, so the app's own state (window size, column
widths, the last tabs, tags) is fine. What is missing is nothing; this row
is here to say the app's state is not a gap and must not be mistaken for
one.

### A hidden pane keeps its geometry, and reports visible

The driver's widget JSON carries a `visible` flag per widget, and a hidden
box's children report `visible: true` with the geometry they were laid out
with. So "what is on the screen" cannot be read off one widget: with two
panes built and one hidden, the hidden pane's breadcrumb and tabs still
say the folder's name, and its grid still has a width.

Smallest API: propagate `visible` down the tree in the driver's
`/widgets` JSON, or a `shown` flag that accounts for the ancestors.

Where it would be called: every driver spec that asks "is X on the
screen". Until then the specs walk the parent chain themselves —
`shown_raw` in `tests/ui/spec_window.ae`, `spec_tabs.ae` and
`spec_panes.ae` — and ask about the chain, not the widget.

### A driver cannot type a printable key into a field

The driver's routes click, toggle, set a field's whole text and fire
shortcuts; there is no route that puts one printable character into a
focused text field, and `/window/key?combo=t` dispatches through the
shortcut system without reaching the field. A real keypress does reach a
field's `onkey` — the macOS backend reports keys like `"a"` and
`"space"` — so an app that narrows a list as you type works for a person
and cannot be driven for a spec.

Smallest API: `POST /widget/{id}/key?name=t`, delivering one key to one
widget the way a keypress does.

Where it would be called: any spec that types character by character.
Until then the command palette narrows on a slow tick as well as on its
field's own key (`palette_tick` in `app/explorer`), which is what makes it
testable; the tick is commented as such where it is.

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
### A user action waits on the UI thread

An action of the user's own — `"terminal"` or `"program"` — runs where it
is fired from: the menu's closure, on the UI thread, and waits. `std.os`
has no fire-and-forget that reaps: `run_capture` and `os_run` block until
the child exits (which is what keeps them zombie-free), and `os_spawn`
hands back a pid the app would have to keep a reaper for. So a user action
that takes a second takes the window with it for that second.

Smallest API: nothing missing exactly — `os_spawn_raw` plus a reaper is
the shape — but the reaper belongs to the job queue (step 12), which owns
progress, pause and cancel for the app's own operations too.

What the app does meanwhile: runs it and waits, and says so in the status
bar. Short commands only until the queue exists; the actions DSL's shape
does not change when it does — only the call inside `run_user_action`.

### The terminal kind is macOS only

`"terminal"` tells Terminal.app to run the line, through AppleScript.
PROMPT.md builds for macOS first, and that is where it is; on Linux the
same word would want `$TERMINAL -e` (or `xdg-terminal-exec`), on Windows
a console of its own. Neither is here yet.

What the app does meanwhile: nothing portable to fall back to, so on
those platforms the kind fails with whatever the shell says and the status
bar carries it. The kind's name stays; only its body is per-platform.
