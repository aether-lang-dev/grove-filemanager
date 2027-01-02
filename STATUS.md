# STATUS.md — Grove at wrap-up

Written 2026-12-22. `PLAN.md` §11 remains the resume document; this is the
wrap-up: where the plan stands, what was actually pulled from each MIT
input (and where Grove diverged from what the plan said to pull), and what
is left. `PROGRESS.md` has the pictures step by step, `NOTICE` is the
provenance record in licence-shape, `GAPS.md` plus its two-way exchange
with aether-ui (`GAPS_response1.md`, `GAPS_reply1.md`) is the toolkit
dialogue.

## 1. Where the plan stands

Steps 1–10 of PLAN.md §7 are done; each ended green, with screenshots
looked at, a `PROGRESS.md` entry and a commit:

1. The skeleton: one folder, one details view, the model behind it.
2. The changes to the disk: create, rename, copy, move, delete, trash
   (`fsops`: the plan-then-write rule — nothing is written until the whole
   batch has been checked, and a clash asks once for the batch). Seven ways this step could
   lose a file were fixed on 2026-12-22 (`ASSESSMENT.md` §4).
3. The preview pane.
4–5. Search and the rest of the chrome as planned.
6. Tabs: browser-grade, two lock levels, pin, drag, sets, the state file.
7. Two panes on demand: source and target, copy/move over, swap, send
   across, a key to go to the other, and a line over the one in use.
8. The command palette: every command by name, keys rebindable at runtime.
   Letters typed at the list go to a name.
   **Get Info**, with permissions that can be changed and undone.
9. The views package: flat view, tags as chips, tree-in-grid with
   expand-to-depth, saved layouts per folder with inheritance, list and
   icon views, the gallery, the disk map (outline, cushioned treemap, kinds).
10. Context actions, first slice: conditions as data on the command, the
    modify layer fixed and applied after the built-ins exist, the user's
    own actions firing for real, the Actions menu refilled on every
    selection change, `my-explorer.ae`.

What is left, in the plan's order:

- **The §8 second pass** landed on 2026-12-23: a right click on files, the
  empty part of a listing, a tab, a picture or the disk map; actions run once
  for each, that ask for a value or say what they will do first, and items
  shown only with a key held. Menus inside menus and check marks landed on
  2026-12-24 (`action_under`). Left: pictures beside items.
- **Step 11 — power tools**. Three landed on 2026-12-23, in the Tools menu,
  each one job and one step to undo: **Rename many** (a pattern of tokens,
  find and replace with expressions, case, a live preview, presets),
  **Synchronise folders** (the two panes compared; every row can be turned
  round, dropped or left) and **archives** (compress to zip or tar.gz,
  extract zip, tar and tar.gz). Then **Find duplicates** (by size, then
  contents, below the folder; one of every set is always kept) and
  **Checksums** (SHA-256, 384 and 512 for a selection, MD5 and SHA-1 checked, compared with a
  pasted one, saved as `shasum` saves them, and verified from such a file).
  Then **Compare two files**, side by side by lines or as hex, with keys for
  the next and previous difference.
  Then **bookmarks** for folders, in the sidebar, and **the stash**: files put
  aside from many folders, shown as one list and copied or moved together.
  Then **archives browsed like folders**: a zip, tar or tar.gz opens in the
  pane, read only, with the preview working, and files are copied out of it.
  And **saved selections**: a name for what is selected, chosen again from
  the Selection menu, which goes to its folder if need be.
  **Files are dragged** onto the stash, a bookmark, a place or drive, the
  trash, a tab, a segment of the path, a folder's row or the other pane:
  moved, or copied with Option held. Carried **out of the window** they go to
  any program that takes files. **Bookmarks go in groups** that shut.
  Archives are read, made and extracted, which is what PROMPT.md asks;
  changing one in place is not in it.
- **Step 12 — the job queue and operations panel** — done on 2026-12-24
  but for one thing. Every batch runs off the UI thread, one after another in
  each of three queues.
  The panel says how much of how much, how fast and how long still; a pause
  or a stop is noticed in the middle of a file, and what is stopped leaves
  nothing of itself; what waits has a row, and can go sooner or not at all.
  Undo (Cmd+Z) and Redo (Cmd+Shift+Z), across both panes. A folder moves to
  another volume. Files dropped in from other apps are copied into the pane
  in use. The folder on the screen is watched, and follows what others do.
  Closing the window on a job asks first, and ends it cleanly.
- **Open With…** — the programs of the machine, with the one last used for that
  kind of file first; or any other, by typing its name.
- **File icons** — in front of every name, drawn here by kind, and large in
  the icon view. The system's own wait on the toolkit (GAPS.md).
- **Thumbnails** — a picture is itself in the icons and the tiles, read off the
  window's thread, only when it is on the screen; View ▸ Thumbnails.
- **Columns** — a Columns menu shows and hides them, permissions among them;
  their order and widths are remembered, for both panes, and a configuration
  can say them (`columns_at`).
- **Step 13 — look and polish**: light, dark, accents and the toolbar landed
  on 2026-12-23. So did a theme editor. Not landed: the
  animations that explain something, the last 10%.

- Sorting 100,000 names downwards takes three times as long as upwards (379 ms and
  121, on a worker): the composite key cannot run down a column of text.

Suite on 2026-12-25: **387 unit specs and 334 window specs**, on a Mac.
`./run_tests.sh` runs both; `./run_tests.sh unit|ui` one half.
`tools/shot.sh <name>` screenshots the real window, light and dark, into
`shots/`.

Windows: builds and runs, and its specs are green (`PROGRESS.md`, "Windows");
not yet looked at on a screen. Use an MSYS2
MINGW64 shell.

Aether: 0.1062.0 or later, as released. It is moved on as Aether is: older ones are
not tried. The settings file is `std.recoverable`'s to keep. `build.sh`
uses the `ae` on PATH and says so when it is too old. (Until 2026-12-23 it was
built here from its commit, before the release.)

Toolkit state: aether-ui pinned at `b4f0d714`; `build.sh` exports `AETHER_UI_WITH_DRIVER=1`
because the toolkit's build now leaves the driver out unless asked for it.
Measured along the way: a folder of 102,000 files lists in 6 ms, stats in
141 ms, builds its sorted view in 168 ms; the same folder searches end to
end in 65 ms.

One open thread with aether-ui, in `GAPS_reply1.md`: the Edit-menu merge rule for
a bar that already has a menu titled "Edit" — until then the text fields have no
platform Command-C/-V/-X/-A. (The other, a short grid that did not fill its pane,
was mended in aether-ui `a9e3fc0b`.)

And two facts the reply settled, recorded so they are not re-litigated:
the right click is in use (`on_secondary_click`); and the
grid's two `datagrid_fit_height` calls were Grove's own bug, now gone.

## 2. What was pulled from each MIT input

`NOTICE` is the record in licence shape: nothing below is code taken from
an input — every line of Grove is written here in Aether, against
aether-ui. What follows is the same list as behaviour, with what actually
landed and where Grove diverged from PLAN.md §3's "best ideas to take".

### EdenExplorer (MIT, Rust + egui, Windows)

Plan said: multi-key sort; tags and folder colours as chips; a
folder-size column filled in the background; breadcrumb segments as drop
targets; an inline-editable breadcrumb with pseudo-paths; a listing
streamed off the UI thread; plugins out of process over JSON lines.

Landed: **multi-key sort** (several sort keys built up by Shift-clicking a
header; `session.add_sort`); **tags and colour rules shown as chips**;
**the listing streamed off the UI thread** — Grove's shape is a two-pass
paint over `ui.background` (names first, then sizes and order), not
EdenExplorer's worker protocol, which is the divergence worth naming: the
plan's "streamed async listing" became the session's two-pass listing,
and the search slices chain the same way; **breadcrumb drop targets**,
with the sidebar, tabs and folders' rows as well; and, on a right click, the
folders beside a segment's (2026-12-24).

The **folder-size column** landed on 2026-12-23: off until asked for
(View, Folder Sizes), added up in the background.

**Typing a path** landed on 2026-12-23, pseudo-paths with it: Cmd+L, or a
click on the empty part of the bar. `~`, `$NAME`, `..`, `-` for the folder
before, a place's or a bookmark's name, a file's path (its folder, with it
selected), and paths pasted in quotes, from a terminal or as `file://`. Tab
finishes one. (This file used to say a typed path had landed earlier; there
was a state for one, and nothing to type it in.)

Not landed: **out-of-process plugins** — never taken; Grove has no plugin surface.

### FileManagerNet (MIT, ASP.NET + vanilla JS, web)

Plan said: a text preview that guesses an encoding and remembers a manual
choice; image-viewer keys; a safe Markdown preview; a clash check over the
whole batch before anything is written, with one prompt for it; "…"
breadcrumb overflow; seven layouts; one disk scan shared by simultaneous
listings; its 87 end-to-end tests as a feature checklist.

Landed: **the clash pre-check** — plan-then-write over the whole batch,
one prompt for the batch, the single strongest idea in the input; **the
long-path breadcrumb** — a path too long for the bar folds its middle and
opens on a click (`crumb_full`); and the **87-test list as a checklist**:
Grove's specs are written per feature against fixture folders rather than
ported, but the list is what PLAN.md §8 pointed at and what the spec files
followed.

**Encoding detection** landed with aether#4171: the preview and the
content search read UTF-16, UTF-32 and Windows-1252, and the preview says
which it was.

The **Markdown preview** landed on 2026-12-23: a page by default, its source
at a press. HTML is dropped and its words kept, nothing is fetched, and a link
opens a web page or a file beside it and nothing else. Its words can be
selected since 2027-01-02, a paragraph at a time, and copied; while they have the
focus Cmd+C and Cmd+A are theirs, and not the list's.

The **image viewer** landed on 2026-12-23: Space on a picture, or a click on
one in the preview or the gallery. The input's keys (`+ - 0 1 r f` and the
arrows) and its range of zoom, with next and previous besides. Two
fingers zoom it since 2027-01-02, and change the size of the icons in the icon
view; Ctrl with the wheel does the same on Linux and Windows. It copies what it
shows, turned as it is, and a picture on the clipboard is pasted as a file.

The **remembered choice** of encoding landed on 2026-12-23 too: a picker over
the text in the preview, kept for every file with the same ending.

The **seven layouts** landed on 2026-12-24: details, list, tiles, and icons in
four sizes that go across the window as well as down it.

Decided against: the **shared disk scan**. FileManagerNet is a server with many
people reading the same folder; Grove has two panes at the most. Sharing would
save one background read when both show the same folder, and could give a pane a
scan that began before a change it should show.

### FileExplorer (MIT, but built on DevExpress)

Plan said: tree in the grid with expand-to-depth; saved layouts per folder
with inheritance; tags that survive moves; one expression language shared
by computed columns, batch rename and menu items; user-defined menu items
with filters. Its best features (the combined tree-grid, the spreadsheet
filters, the conditional formatting) are DevExpress's grid, so there was
never code to carry over.

Landed: **tree in the grid with expand-to-depth** (Cmd+Shift+O, and
Cmd+Shift+] to a depth); **saved layouts per folder with inheritance**
(a folder with no layout takes the nearest ancestor's); **tags keyed by
path, surviving a rename inside the app** (the map key moves with the
file); and **user-defined menu items with conditions** — reborn as step
10's actions DSL, where the "filters" became conditions-as-data on the
command.

**The one expression language** landed on 2026-12-24 (`app/formula`), written
from the idea and not from its code: a menu item's condition (`action_if`), a
new name in Rename many (`{= … }`) and columns of one's own are all in it.

### Shell / Nilesoft (MIT, C++, Windows context menus)

Plan said (§3 and the §5 sketch): conditions as properties on each item
rather than a DSL of its own; a modify layer that hides, moves or renames
a built-in by id; items revealed only while a modifier key is held;
command kinds (a program with arguments built from the selection, a
command in a terminal, once per item or once for all); icons; multi-column
menus; conditional imports.

Landed: **conditions as data on the command** — the selection's count
(none/one/many), the kind every selected entry must be (file/folder/
alias), and a glob every selected name must match, AND-ed; **the modify
layer by stable id** — hide, rename, regroup and condition a built-in
without rewriting it, recorded in the config and applied after the
built-ins exist; **command kinds** "terminal" (AppleScript on macOS) and
"program" (a command line through the shell), with `${sel.path}`,
`${sel.name}`, `${sel.ext}` and `${sel.dir}` filled from the selection;
user actions in the palette, the keymap and the menus like any built-in.

Landed on 2026-12-23: **modifier-revealed items** (`action_held`),
**run-once-per-item** (`action_each`, or `${sel.paths}` for all at once), and
**ask-first and confirm-first** (`action_ask`, `action_confirm`), in a right
click whose contents a configuration can say (`right_click_at`).

Not landed: **icons**; **multi-column menus**; **conditional imports**.

Where Grove diverged from the plan's §5 sketch, and why: the sketch wrote
the language as nested trailing blocks — `actions { menu("Copy path") {
item(…) { when_many(); run { … } } } }`. That shape is not buildable in
Aether as sketched: a nested config block cannot see the enclosing
context (a `builder … with` factory is zero-arg), so the language shipped
**flat** — `action`, `action_when`, `hide_action`, `rename_action` and
`group_actions` as record-then-apply words inside the one config block.
Nilesoft's `modify … move_to` became `group_actions` (a command's group
is its menu), and a menu inside a menu is `action_under`.

### Double Commander and Explorer++ (GPL-2.0 / GPL-3.0)

Pictures and feature notes only — their source is not in this folder and
was not read or fetched, and nothing from it is in Grove as code,
algorithm, structure, identifier or string. The behaviours below were
designed here from the descriptions in `inputs/gpl-pictures/`:

Landed: two panes with a source and a target (Double Commander); the flat
view; the quick filter that narrows as you type; tab locks at two levels
and browser-grade tabs (Explorer++, Grove); F2 cycling between name,
extension and whole name; colour rules; grouping independent of sorting.

Queued, pausable transfers landed on 2026-12-23. So did
the synchronise-directories grid and the multi-rename with a live preview.
The stash landed too.
The display strip is partial: the preview pane and the status bar
carry what a strip would, but there is no separate strip widget.

## 3. Licence compliance

Grove is MIT (`LICENSE`). The four MIT inputs were read and their ideas
taken, with `NOTICE` naming each; the GPL inputs were looked at as
pictures and notes only; aether-ui's two copyleft islands
(`apps/grand_perspective`, GPL-2.0; `apps/falling_blocks`, GPL-3.0) were
never copied from; the inputs' screenshots are reference for this folder
and are never shipped in the app.

## 4. What "done means" still needs

PLAN.md §10: all of `PROMPT.md`, on macOS first (done), then Linux
(GTK4), then Windows if a machine is available; every feature with a spec
(the suite is close, minus the step 11–13 features); `./run_tests.sh`
green (it is); `PROGRESS.md` with screenshots of every view in light and
dark (light shots exist for most views; dark is step 13's work);
`GAPS.md` with every gap and its smallest fix (it is, and the two-way
exchange with aether-ui is filed beside it); `NOTICE` crediting what was
carried over (it is, and §2 above mirrors it with the divergences).