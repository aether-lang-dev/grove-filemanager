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
Until then the app moves a file to `~/.Trash` itself, records where it came
from in its own state file, and puts it back with File > Put Back. Finder's
own Put Back does not know about it, and a file on another volume cannot go
(it is a rename). Delete permanently is a separate command, and asks.

### The OS's icon for a file, as image bytes

`file_icon(path)` makes a **widget** carrying the platform's icon
(`NSWorkspace`, the themed GIcon, `SHGetFileInfo`). The details grid is
virtualised: it builds the twenty-odd cells on screen and recycles them, so
a widget per row is not possible, and there is no way to the picture itself.

Smallest API: `ui.file_icon_rgba(path, size) -> ptr`, for a canvas to draw.
The icon is already in hand at `aether_ui_file_icon_create`.

Grove draws icons of its own meanwhile, by kind (`app/icons`), on a canvas
that floats over the start of the Name column (`app/iconstrip`). With this,
that canvas could draw the system's instead.

### A picture in a cell is always in the middle of it

`datagrid_cell_picture` lets a press through to the cell, and on Windows covers
only what it draws, since `a19be76f`, which the pin has. It is still centred,
with no way to put it at the left, so it cannot go before a name; Grove's icons
stay on their float.

Smallest change: a side for the picture to go to.

### A capture of a hidden window on Windows has the wrong things on top

With no window on a screen, `aether_ui_win32.c` draws a capture widget by
widget in the order they were made, not from the back to the front. A float
over the grid is lost under any row made after it, so Grove's icons are in the
window and not in its pictures.

Smallest change: draw each window's children from the last in Z order to the
first.

### Where a widget is, for dropping one thing on another — closed in aether-ui

`ui.widget_rect` and `ui.widget_shown_rect` say where a widget is and how
much of it shows, and `ui.datagrid_cell_at` which cell a press is in. The
module `dropping` is built on them.

What is still not there: `on_file_drop` says which files came from another
app and not where they were let go, so a drop from Finder cannot be on a
bookmark.

### Asking before the window closes

Closing the window or quitting ends the run loop, and nothing asks the app
first. A copy half way through deserves a question. Grove ends the job
cleanly once the window has gone, which is the next best thing.

Smallest API: `ui.on_close_request(|win: int| -> int { ... })`, where 0 keeps
the window. AppKit has `windowShouldClose:` and `applicationShouldTerminate:`,
GTK `close-request`, Win32 `WM_CLOSE`; the driver needs a way to ask too.

### Dragging files out to other apps

`on_file_drop` takes files in. `draggable(widget, path)` sends one file from
one widget, and the rows of a datagrid are not the app's to hand it, nor can
it carry several. There is no
clipboard for file references — `clipboard_write` takes text.

Smallest API: `ui.set_clipboard_files(paths) -> int` and
`ui.clipboard_files() -> ptr` (a list), backed by the platform's file
drop / CFFileDescriptor / `CFHDROP`.

Where it would be called: `fsops` — copy and cut put the selection on the
clipboard for Finder to paste.

### Extended attributes — closed by aether#4171

Tags are on the file, in `dev.aether-lang.grove.tags`, so they follow it
wherever it goes. Where a volume or a file will not take one they are kept
in the app's state by path, and follow what the app itself moves. Two
limits: they are not Finder's tags (those are a binary property list under
Apple's name), and a tag on a symbolic link lands on what it points to.

### Image decoding beyond what `vg.image` takes

The gallery and the preview need thumbnails of JPEG, WebP and HEIC. What
`image(path)` and `image_from_bytes` decode is whatever the backend's
image loader does; on macOS that is ImageIO, which covers most of them,
but there is no way to ask, and no thumbnail at a size.

Smallest API: `ui.image_thumbnail(path, max_px) -> string` (base64 PNG),
cached by the toolkit with a size cap.

Grove makes its own now (`app/thumbs`), from the whole picture, decoded. Two
things a system's thumbnail would add: a camera's file has a small one in it
that is quicker to read, and there is no asking whether a file is only in the
cloud, so showing its folder as icons may well fetch it (not tried).

### Reveal in Finder / open with a chosen app

`open_url(path)` opens with the default application only.

Smallest API: `ui.reveal(path) -> int` and `ui.open_with(path, app) -> int`.

### Volume list and mount events

`fs.mounts()` reads the table once. Nothing says a drive arrived or left,
so the sidebar's volumes are read when the window is built and never again.

Smallest API: `fs.watch_mounts(cb)` or a notification on the backend.

### Text encoding for content search — closed by aether#4171

`encoding.text_detect` and `text_decode` are called in
`search.content_allowed` and in the preview. A manual choice, for when the
guess is wrong, is the app's to add.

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

### Right-click menus — in use since 2026-12-23

`on_secondary_click` and `menu_popup`, with the menu filled as it opens. Two
small things are missing:

- **The driver's `/widget/{id}/secondary_click` takes no `mods`**, as `/click`
  does, so no spec can hold Shift while it right-clicks. What Shift adds is
  tested without a window (`spec_acting`).
- **`menu_popup` opens at the pointer only**, so a key cannot open the menu
  beside the row the cursor is on.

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

### A filling grid's root stays at its rows' height

`datagrid(0, 0, 0, 0, 0)` is documented to fill the region it is given and
follow the window (`docs/design/data-grid.md`, `examples/gridfill_demo`,
whose spec measures it at several window sizes). In the explorer it does
not: the grid's own container takes the region — 656 px — and the grid's
root stays at its header plus rows, 545 px on the twenty-one-row fixture,
and stays 545 after `POST /window/resize?w=1500&h=900` grows the region to
756. Measured at the old pin (c1537a4c) and at main (6c5d9bbe), in one
pane, in two panes, and in two panes with the preview shown.

Two wrong turns are written down here so they are not retaken:

- The app called `datagrid_fit_height` twice — in `on_layout` and in
  `session.refresh` — passing the PANE's height, which is the toolbar's
  and the banner's too. The grid came out 72 px taller than its room, was
  clipped by its container, and its horizontal scrollbar sat below the
  visible edge until the next window resize. aether-ui's reply
  (`GAPS_response1.md`, 2026-12-21) found this; the calls are gone, and
  `datagrid_fit_height` is for a grid of a fixed number of rows, not a
  filling one (its comment was corrected in 6c5d9bbe).
- The earlier version of this row blamed the toolkit, and its repro did
  not compile: it used `pane` and `g` inside the blocks that assign them
  (E0300).

The open question is what aether-ui's table reads as "grid" — its
no-call build says "zstack 656, grid 656", and here the container fills
while the grid's root does not, in every state above. The widget with
`role: grid` is the root; the containers above it carry no role. If their
656 is the root, the two measurements disagree and the states they ran
are the ones to compare; if it is a container, this row is a duplicate of
a behaviour that already works and the skipped spec in
`tests/ui/spec_window.ae` comes back the moment that is settled.

Repro, on macOS, at c1537a4c and at 6c5d9bbe — compiles and runs:

```aether
import ui (window, vstack, hstack, height, text, datagrid, cells, headers)

main() {
    window("fill", 900, 700) {
        vstack(0) {
            hstack(4) { height(34); text("bar") }
            datagrid(0, 3, 0, 0, 0) {
                cells() callback |r: int, c: int| { return "row ${r} col ${c}" }
                headers() callback |c: int| { return "col ${c}" }
            }
        }
    }
}
```

Read back `GET /widgets`: the grid's container and the vstack inside it
take 642; the grid's root is 41 — header and three rows, no more. And
`on_layout` on the grid's own widget reports 41, not 642: the region is
not what the root is given at layout time, so there is no layout callback
to read the region from and fill the root with — the container simply does
not pass it down. Width
is a separate, settled matter: a filling grid adds columns, it does not
stretch them, so a window wider than the columns leaves space to the
right by design.

### Sorting 100,000 rows by a text column runs the general comparator

The composite sort key (`model.composite_key`) covers every switch except
grouping and a key running *down* a column of text, so "Name, descending"
on a huge folder goes through the slower path — 379 ms against 121 ms for
the same folder ascending. Both are on a worker, so neither blocks the
window; the slower one is simply slower.

### A user action waits on the UI thread — closed by aether#4171

`os.spawn_detached` starts it and lets it go. The other side of that: the
app can say it started, not how it ended.

### The terminal kind — one way on each system

Terminal.app through AppleScript on a Mac. On Linux `$TERMINAL`, or the first
that is there of `xdg-terminal-exec` and eight more. On Windows PowerShell,
which `start` gives a window of its own; it takes a line of 2,900 letters.

### On Windows, what Aether 0.1023.0 does not do

Found on 0.1020.0. The first two and `path_dirname` were looked at again on
0.1023.0 and are the same. All are with whoever is mending Aether now.

- **Text is read in the machine's old code page.** Aether has a manifest that
  says UTF-8 (`runtime/windows/aether.manifest`), and `ae build` links it when
  `aether_manifest.o` is in its `lib`, but the Windows release has no such file
  and aether-ui's `build.sh` never links it. Without it a file called
  `café.txt` cannot be opened, and one that is made gets another name. Grove's
  `build.sh` makes the object and passes it to gcc in `EXTRA_INCLUDES`. The unit
  specs go through `ae run`, so for them it has to be copied into the toolchain,
  `build/manifest.o` to `lib/aether_manifest.o`, after each new release.
  And before the first run: `ae run` keeps what it built, and does not build it
  again for the object's sake (`AETHER_CACHE_DIR` gives it an empty place). Fix:
  put the object in the release, and link it in aether-ui.
- **`fs.statvfs` always fails** ("no statvfs on Windows"). The drives are
  listed, and not how full they are; `GetDiskFreeSpaceExW` has all three
  numbers.
- **`fs.file_stat` follows a link**, where it does not on a Unix. `fs.stat`
  can be told not to, and Grove uses that throughout (`pathname.look`).
- **`os.spawn_detached` of PowerShell does nothing and reports nothing**: it is
  given no console, and PowerShell ends without one. Grove starts it through
  `conhost.exe --headless`.
- **`fs.path_dirname("C:/a")` is `C:`**, which is not the drive's root but
  wherever the program was on it. And on every system `path_basename` and
  `path_dirname` cut at a backslash, which on a Unix is a letter like any
  other: `a\b.txt` came out as `b.txt`. `app/pathname` has its own of both.

### On Windows, what aether-ui does not do (2026-12-23)

- **A split view kept the room of a pane that is hidden**: mended in aether-ui,
  on Windows by `36438e9d` and on a Mac, where closing the preview left the
  list as narrow as it was beside it, by `0cf6a257`. The pin has both.
- **`Option`, a sign with Shift, and Alt with a key alone were not heard**:
  mended by `796ba4b3`, which reads a key the same way on every system. `Cmd`
  is the Windows key there and not Ctrl, by design; `keynames` writes Ctrl.
- **`set_text` on a bound field does not tell its state** there, as it does on
  a Mac and GTK. Renaming thought the name was empty and selected none of it.
  Grove sets the state as well.
- **A field that is hidden keeps the focus.** Grove gives it to the listing.
- **The driver**: its real keys want `Shift+` with a capital and answer the
  same without one, and its Tab moves the focus on though the key was claimed.

### A bar with an Edit menu keeps it — and loses the standard Edit menu

**Worked round.** Grove's menu is called "Selection" now, so the standard Edit
menu is there, and Grove's keymap leaves a key alone when a text field or a
sheet should have it (`key_is_ours` in `explorer`). Undo for files moved to
the File menu. What is below still stands for an app that wants its own
"Edit".

macOS grew a standard Edit menu in 101f307d — Command-C, -V, -X, -A and -Z
reaching whichever text view holds the focus — with two rules: a bar that
already has a menu titled "Edit" keeps it and the standard one is not
added, and an item that already carries one of those keys keeps the key,
the standard item giving it up. The explorer's bar has an Edit menu
(Select all, Invert selection, Clear selection, Tag Selection), so after
moving the pin past 101f307d the standard menu is still not added, and the
path, search, rename and palette fields still have no Command-C/-V/-X/-A:
the app's own commands carrying those keys act on files, not on text.

What is asked: either the standard items merge into an existing
Edit-titled menu, with the app's own keys yielding where they collide, or
the text views take the keys while they hold the focus whatever the bar is
titled. Until one of those, a field cannot be copied out of with the
keyboard — and a file manager whose rename row cannot paste a path is a
small, daily wrong.

Smallest API: a merge rule in the backend for the bar's first Edit menu,
or the keys handled by the text views themselves on focus. The driver
already sends the keys (`window_key`); what it cannot do yet is read back
what landed on the clipboard, so proving the merge needs that route or a
spec that watches a field rather than the clipboard.

### `fs.copy_tree` stumbles on links

A link to a file is copied as the file, and a link to a folder stops the
whole copy with "src is a directory". Extended attributes stay behind. Grove
copies folders itself now (`copying`), for this and to be able to stop.

### A file's date cannot be set

`fs.copy` and `fs.copy_tree` date the copy when it was made, and nothing in
`std.fs` sets a date. So a copy looks newer than its original, and so does a
file moved to another volume, which is a copy.

Smallest API: `fs.set_mtime(path, unix) -> string`, and an option on
`fs.copy` to keep it. `std.tar` has the C for it already.

What the app does meanwhile: Synchronise does not trust a date alone. It
reads two files of one size when their dates differ, and uses the date only
to say which is newer.

### Zip keeps no permissions, dates or links

`std.zip` writes and extracts names and bytes. A script that comes out of a
zip cannot be run until it is given leave, everything is dated now, and
`add_dir_tree` passes over links and empty folders without a word.

Smallest API: the mode and the date on `writer_add`, and
`preserve_mode` / `preserve_mtime` on `extract`, as `std.tar` has them.

What the app does meanwhile: walks the tree itself, so empty folders go in;
refuses to zip a folder with a link in it, and says to use a tar.gz, which
keeps all three.

### No way to set a file's date

`std.tar.extract` restores dates by a function of its own that is not
exported, and `std.fs` has none. So what is copied out of a tar that is being
browsed keeps its permissions and gets today's date; "Extract here" keeps
both. `std.zip` does not give an entry's date at all, and the column is blank.

Smallest API: `fs.set_mtime(path, seconds)`, and `zip.entry_mtime(ar, i)`.

### gzip only in memory

`std.zlib` inflates a gzip file in one piece and with no bound.
`packing` first inflates it with `inflate_raw_max`, to see that it stays
under a gigabyte, and then again for the checksum. A gzip file in several
parts is refused.

Smallest API: a streaming inflate, or `gzip_inflate_max(data, max)`.

### A name passed on can be taken for another module's

When `session` exported an `undo` it had imported, `session.undo(a)` in
`explorer` was compiled as `ui.undo`, and failed on the count of arguments.
Two small modules do not show it, so this is an observation and not yet a
report. `undo_last` and `put_back_picked` are called that to stay clear.

### What the look waits on (2026-12-23)

- **An app cannot choose the window's appearance.** With Dark chosen on a
  light desktop, scroll bars and a field's hint stay light (AppKit's
  `appearance` is never set). Following the system has neither fault.
- **A coloured button loses its padding on a Mac.** `st_bg` takes the bezel
  off and `st_insets` only reaches stacks. So `looks` colours buttons only when
  it has to: when the look and the system disagree.
- **Colouring a button's words brings them back over its picture on a Mac**:
  `button_set_content` hides the title and the new attributed title shows it.
  `glyphs.glyph_colour` puts the picture back each time.
- **A button's words cannot be put to the left.** `text_anchor` is for labels.
  The sidebar's rows are a button as wide as its words and a space beside it
  that is clicked for the same thing.
- **A grid's selection and header colours are fixed**, and light. Ours are
  said by `cell_style`, with the grid's own switched off (`view_only`); the
  headers are coloured again whenever the columns change.
- **A field of one line cannot be asked for its keys.** `onkey` is for text
  areas and does nothing, without a word, on a `textfield`. `window_on_key`
  and the focus do instead (`listen`, in `explorer`).

### A menu outlives what it hangs from, on Linux (2026-12-24)

`menu_popup(m, anchor)` makes the menu a child of the anchor in GTK. When the
anchor is destroyed while the menu is up, the next `menu_clear` is a crash
(`gtk_widget_unparent` from `aether_ui_menu_clear`). Found with the menu of a
path's segment, which choosing from it rebuilds; that menu hangs from the bar
now. A picture's in the gallery still hangs from the picture.

Worse, and found by aether-ui-m6 on the way: a person's click or Return on an
item of a `menu_popup` menu does nothing on Linux, as the menu is taken away
before the item is told. That is every right click in Grove there. The specs
choose through the driver, which goes round it. Both are mended in aether-ui
`aa7a11ee`, not on its `main` yet; the pin wants moving when it is.

### A menu item has no check mark of its own (2026-12-24)

The looks, the columns and the folders beside one are marked with a "✓ " at
the front of the item's words, and three spaces before the others, because a
menu item in aether-ui is only words. What is on or off in the View menu
(hidden files, thumbnails, the preview) has no mark at all: those are commands,
whose words are also the palette's. Wanted: `command_set_checked(cp, on)`.

### A label with several kinds of word in it (2026-12-23)

The Markdown reader and view Grove wrote are in aether-ui now, as `ui.mdtext`
and `ui.markdown`. What is still missing is under them: a label made of runs
(bold, italic, code and links in one wrapped, selectable label). For want of
it `ui.markdown` breaks its own lines, one label for each run, so the words on
a page cannot be selected and a long page is slow to add to. It is F2.5's
`richtext(segments)` in aether-ui's `docs/design/toolkit-envy.md`.

### What the picture viewer waits on, and the keyboard (2026-12-23)

- **On a Mac a shortcut with Shift and a letter fired the one without it, and
  F2 did nothing** — mended by aether-ui `3dbe27d8`, which the pin now has.
- **GTK did not know half of the keys as they are written** (`Space`, `Cmd+[`,
  `Cmd+Option+P`): mended by `796ba4b3`.
- **On GTK a grid had `Ctrl+A`, `Space` and `Ctrl` with an arrow before a
  shortcut did**: mended by `59c7c9e4`, which the pin has. The driver compared
  strings until `796ba4b3`, and so it had not shown.
- **On GTK a sheet hears no shortcut**: it is a window of its own, and only the
  main one has the controller. Alt with an arrow does not step through a
  comparison there; its buttons do.
- **On GTK a real key sent to a window that is not up goes nowhere**, and the
  driver says `"fired":true`. The specs that press them have a window up.
- **`/canvas/{id}/pixel` for a canvas in a sheet** takes it to be 400 by 300 on
  GTK, and past that reads -1, which is white. Give it `w` and `h`.
- **`focused_widget` is only ever about the main window.** With a sheet up, a
  grid that had the focus goes on taking the arrows, Home and End.
  `sheet_show` moves the focus to a speck in the status bar, and
  `sheet_close` puts it back.
- **A canvas in a sheet does not get the arrows on a Mac** from the driver's
  real keys: something in AppKit has them first. The viewer takes its keys
  from `window_on_key`, and claims them.
- **No size on the disk in `fs.Stat`** (Aether): `size` is how long a file is,
  and there are no blocks. So the disk map shows a sparse file, a virtual
  machine's disk say, far bigger than it is. OpenDisk-ae has C for this.
- **There is no asking how many pixels a point has.** The disk map is painted
  two to a point everywhere.
- **Hiding `datagrid_widget(g)` does not give up its room**: it is inside
  another box, which stays. Grove puts the grid in a box and hides that.
- **The disk map hears of changes in the folder that is shown**, and of what
  Grove does anywhere. What others do further down waits for Reload:
  `fs.watch_open` watches one folder.
- **No pinch.** `canvas_on_scroll` has no fellow for a trackpad's magnify.
- **On GTK a window that is `AETHER_UI_HEADLESS` is never put up**, so
  `widget_shown_rect` is empty and no drop lands; `run_tests.sh` uses a
  virtual screen there instead. And the driver's `/focus` marks a text field
  as having the focus without the field being sent real keys.
- **A variable called `linux` does not build on Linux** (Aether 0.1023.0): it
  goes into the C as it is, where gcc has it defined as 1. `unix` too, one
  would think.
