# GAPS.md — what Aether and aether-ui still lack

What Grove needs and cannot have yet, the smallest thing that would mend it, and
what Grove does meanwhile. None of it is worked round with C. What has been mended
is taken out; `git log GAPS.md` has it.

Looked at again on 2026-12-24, against aether-ui `94a0ad0a` and Aether 0.1025.0.
**[4205]** is mended in [aether#4205](https://github.com/aether-lang-dev/aether/pull/4205),
which is not in a release yet.

## Aether

### Files

- **The trash.** Nothing in `std.fs` puts a file in it or takes it out. Grove moves
  it there itself and remembers where from. So Finder's own Put Back does not know,
  and a file on another volume cannot go. Wanted: `fs.trash(path)` and
  `fs.trash_restore(id)`. There is a design in the pull request,
  `docs/design/fs-trash.md`.
- **A file's date cannot be set.** A copy, and what comes out of a tar that is being
  browsed, is dated now. Synchronise therefore reads two files of one size when their
  dates differ. Wanted: `fs.set_mtime(path, seconds)`, and `fs.copy` able to keep it.
- **No size on the disk, and no date of making, in `fs.Stat`.** The disk map shows a
  sparse file far bigger than it is, and there can be no Created column. The first is
  in **[4205]**.
- **`fs.copy_tree` stumbles on links**: one to a file is copied as the file, and one
  to a folder stops the copy. Attributes stay behind. Grove has its own (`copying`).
- **Nothing says a drive came or went.** Grove goes on asking `fs.mounts()`.
- **`fs.watch_open` watches one folder**, so the disk map hears nothing of what others
  do further down until Reload.

### Archives

- **Zip keeps no permissions, dates or links**, and gives no entry's date. Grove will
  not zip a folder with a link in it and says to use a tar.gz; the date column is
  blank. Wanted: the mode and date on `writer_add`, `zip.entry_mtime(ar, i)`, and
  `preserve_mode` and `preserve_mtime` on `extract`, as `std.tar` has.
- **gzip only in one piece in memory, with no bound.** `packing` inflates it twice, to
  see that it is under a gigabyte. A file in several parts is refused. Wanted: a
  streaming inflate, or `gzip_inflate_max(data, max)`.

### Windows

- **[4205] Text is read in the machine's old code page**, so `café.txt` cannot be
  opened: the release has no `aether_manifest.o`. Grove's `build.sh` makes it and links
  it. For the unit specs it has to be copied into the toolchain, as
  `lib/aether_manifest.o`, after each release and before the first `ae run`. aether-ui's
  `build.sh` does not link it either.
- **[4205] `fs.statvfs` always fails**, so how full a drive is, is not known.
- **[4205] `fs.file_stat` follows a link.** Grove uses `fs.stat` (`pathname.look`).
- **[4205] `os.spawn_detached` of PowerShell does nothing and says nothing.** Grove
  starts it through `conhost.exe --headless`.
- **[4205] `fs.path_dirname("C:/a")` is `C:`**; and on every system it and
  `path_basename` cut at a backslash, which on a Unix is a letter. `app/pathname` has
  its own.

### The language

- **[4205] A variable called `linux` does not build on Linux**, where gcc has it defined
  as 1. Tried again on 0.1025.0.
- **A name passed on can be taken for another module's.** With an `undo` that `session`
  had imported and exported, `session.undo(a)` was compiled as `ui.undo`. Two small
  modules do not show it. Hence `undo_last` and `put_back_picked`.
- **Sorting 100,000 names downwards takes three times as long as upwards** (379 ms and
  121): the composite key cannot run down a column of text. It is on a worker. This
  one is Grove's own to mend.

## aether-ui

### Menus and keys

- **A menu cannot hold a menu**, so the Actions menu is one flat list. Wanted:
  `menu_item_menu(parent, child)`, or `submenu(label) { … }`.
- **A menu item has no check mark.** Some have "✓ " in front of their words; the
  switches in the View menu show nothing. Wanted: `command_set_checked(cp, on)`.
- **On Linux a popped menu opens under its anchor**, not at the pointer: a row's comes
  up below the bottom of the window. Reported 2026-12-24.
- **`menu_popup` cannot be told where**, so a key cannot open the menu beside the row
  the cursor is on.
- **On Linux a sheet hears no keys**, being a window of its own. Alt with an arrow does
  not step through a comparison there, and changing a key is asked in the palette.
- **`focused_widget` is only about the main window.** With a sheet up, a grid that had
  the focus goes on taking the arrows; `sheet_show` puts the focus elsewhere.
- **A field of one line has no `onkey`**, and does not say so. `listen` in `explorer`
  hears the window's keys and asks which field has the focus.
- **On Windows a field that is hidden keeps the focus, and `set_text` on a bound field
  does not tell its state.** Grove does both itself.

### The mouse, and other apps

- **Which button was clicked is not said**, so there is no middle click to open a tab,
  and no buttons 4 and 5 for Back and Forward. Cmd-click does the first. Wanted: the
  button in the click callbacks, or in `modifiers()`.
- **Files cannot be dragged out of a grid**, nor several at once, and **the clipboard
  has no files**, only text: nothing can be copied here and pasted in Finder. Wanted:
  `set_clipboard_files(paths)`, `clipboard_files()`, and a grid's rows draggable.
- **`on_file_drop` does not say where**, so a drop from Finder cannot be on a bookmark.
- **No pinch.** `canvas_on_scroll` has no fellow for a trackpad's magnify.
- **A file cannot be shown in Finder, or opened with a chosen app**: `open_url` is the
  default app only. Wanted: `reveal(path)` and `open_with(path, app)`.
- **Nothing asks before the window closes.** A copy half way through is ended cleanly
  once it has gone. Wanted: `on_close_request`, where 0 keeps the window.

### Grids, tabs and panes

- **A filling grid stays as tall as its rows** when its room is taller: 545 in 656, and
  still 545 after the window grows by 100. `spec_window` has it as a skipped test,
  tried again today.
- **A grid's selection and header colours are fixed, and light.** Grove says its own
  through `cell_style`, and colours the headers again when the columns change.
- **A picture in a cell is always in the middle**, so it cannot go before a name. The
  file icons are on a canvas that floats over the column.
- **Hiding `datagrid_widget(g)` does not give up its room.** Grove hides a box round it.
- **`ui.tabs()` is fixed once built**: no adding, removing, renaming or moving. The tab
  strip is a row of `each`, with `reorderable` over it.
- **A split view gives a third pane no width.** Grove has one split inside another. (Not
  tried again since it was found.)

### Pictures and looks

- **The system's icon for a file only comes as a widget**, not a picture to draw, so
  the icons are Grove's own. Wanted: `file_icon_rgba(path, size)`.
- **No thumbnail from the system.** Grove decodes the whole picture, which is slower for
  a camera's, and may fetch one that is only in the cloud (not tried). Wanted:
  `image_thumbnail(path, max_px)`.
- **There is no asking how many pixels a point has.** The disk map draws two.
- **An app cannot choose the window's appearance.** With Dark chosen on a light desktop,
  scroll bars and a field's hint stay light.
- **On a Mac a coloured button loses its padding, and colouring its words brings them
  back over its picture.** `looks` and `glyphs` work round both.
- **A button's words cannot be put to the left.** The sidebar's rows are a button and a
  space that is clicked for the same thing.
- **A label has one kind of word in it.** `ui.markdown` makes one for each run, so the
  words on a page cannot be selected. Wanted: `richtext(segments)`.

### The driver, for tests

- **What is in a hidden box is still `visible`, with its size.** Specs walk up the
  parents themselves.
- **No key can be typed into a field**, only its whole text set. The palette narrows on
  a slow tick as well, for that.
- **`/widget/{id}/secondary_click` takes no `mods`**, so Shift with a right click is only
  tested without a window.
- **On Linux a headless window is never put up**, so nothing can be dropped on it, and a
  real key sent to it goes nowhere though `"fired":true` is the answer. `run_tests.sh`
  uses a virtual screen. `/focus` marks a field without real keys reaching it, and
  `/canvas/{id}/pixel` for one in a sheet needs `w` and `h`.
- **On a Mac a canvas in a sheet is not sent the arrows.** The picture viewer listens to
  the window.
- **On Windows a capture of a hidden window has things in the order they were made**, so
  Grove's icons are in the window and not in its pictures; and its Tab moves the focus
  though the key was claimed.
