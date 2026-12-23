# Planning: a file explorer in Aether and aether-ui

`PROMPT.md` is the target: what the explorer must do and feel like. This
document is how to get there: what each input is good for, what you may take
from it, which aether-ui widget or Aether module does each job, how to shape
the code in the builder style, the order to build in, how to test, and what
is known to be missing.

Set up on 2026-12-19; steps 6 through 10 landed 2026-12-20 and 21. Aether
is built from a pinned commit by `./toolchain.sh`, into `build/toolchain`:
run it once before `./build.sh`. The script says why.
aether-ui is the submodule `ext/aether-ui`
(https://github.com/aether-lang-dev/aether-ui, pinned at 4ff61698 — moved
from c1537a4c to take aether-ui's reply to GAPS.md; see §11).

## 1. The folder

```
PROMPT.md        the target (the one prompt)
PLAN.md          this
LICENSE          MIT
my-explorer.ae   the sample configuration a user owns (§9); build.sh builds it
inputs/          what came before (read §2 first)
  EdenExplorer/          MIT, Rust + egui, Windows        (submodule)
  FileManagerNet/        MIT, ASP.NET + vanilla JS, web    (submodule)
  FileExplorer/          MIT, C# WPF + DevExpress, Windows (submodule)
  Shell/                 MIT, C++, Windows context menus   (submodule)
  FileExplorer-screenshots/   its README's 20 pictures (fetched)
  gpl-pictures/          Double Commander and Explorer++: pictures + notes
  INPUTS.md              what each input is, its best ideas, where to look
  fetch-pictures.sh      fetches the pictures (they are not in git)
ext/aether-ui/   the toolkit (submodule)
app/             the explorer (yours to create)
GAPS.md          what Aether or aether-ui lacks (yours to keep)
PROGRESS.md      what works, with screenshots (yours to keep)
STATUS.md        the wrap-up: where the plan stands, what came from where
```

## 2. Licence rules (read before opening an input)

The explorer is **MIT**. Every input is one of three kinds:

| Input | Licence | What you may do |
|---|---|---|
| EdenExplorer, FileManagerNet, Shell | MIT | Read the code, port ideas and algorithms, even translate pieces. Anything carried over substantially gets a line in `NOTICE` (project, author, licence, what was taken), as aether-ui does for its apps. |
| FileExplorer | MIT, but built on DevExpress (commercial) | Ideas only in practice: its best features (combined tree-grid, spreadsheet filters, conditional formatting) are DevExpress's grid, so there is no code to carry over. Its own logic (tags, layouts, formulas, menu items) is MIT and may be ported with a `NOTICE` line. |
| Double Commander (GPL-2.0), Explorer++ (GPL-3.0) | GPL | **Pictures and descriptions only.** Their source is not in this folder; do not fetch it, read it or copy anything from it (code, algorithms, structures, identifiers, strings). Look at `inputs/gpl-pictures/` and design your own. |

Two more traps:
- aether-ui's `apps/grand_perspective` (a disk-usage treemap) is **GPL-2.0**,
  a copyleft island inside an MIT repo. Do not copy from it. Everything else
  in aether-ui is MIT; `apps/falling_blocks` is GPL-3.0 as well.
- The screenshots in `inputs/` are their projects' property: reference for
  this folder, never shipped in the app.

## 3. The inputs, and what each is best at

Full notes are in `inputs/INPUTS.md`. The short version:

| Input | Best ideas to take | Where |
|---|---|---|
| **EdenExplorer** | Multi-key sort (Shift-click adds, Ctrl-click removes); tags and folder colours as chips; background folder-size column; breadcrumb segments as drop targets; inline-editable breadcrumb with pseudo-paths; streamed async listing; plugins out of process over JSON lines | `src/core/utils/sorting.rs`, `src/gui/windows/containers/{itemviewer,tags}.rs`, `docs/DIRECTORY_SIZE_ALGORITHM.md`, `docs/plugins/ARCHITECTURE.md`; pictures `featureslist.png`, `appcomparison.png`, `demo.gif` |
| **FileManagerNet** | Text preview with encoding detection and a remembered manual choice; image viewer keys; safe Markdown preview; batch clash pre-check; "…" breadcrumb overflow; seven layouts; one disk scan shared by simultaneous listings; 87 end-to-end tests as a feature checklist | `src/FileManagerNet/wwwroot/js/fmnet.ui.js` (encodings ~1597, viewer ~1397, markdown ~990, clashes ~698), `fmnet.js`, `Services/DirectoryListingCache.cs`, `tests/FileManagerNet.E2ETests`; pictures `docs/screenshots/` |
| **FileExplorer** | Tree in the grid with expand-to-depth; saved layouts per folder with inheritance; tags that survive moves; one expression language shared by computed columns, batch rename and menu items; user-defined menu items with filters | `Persistence/FolderLayout.cs`, `Core/TagManager.cs`, `Core/CustomFunctions.cs`, `Persistence/MenuItem.cs`; pictures `inputs/FileExplorer-screenshots/` |
| **Shell** (Nilesoft) | The context-menu language: conditions as properties on each item (`mode`, `type`, `find`, `where`), a `modify` layer over built-ins by id, modifier-key-revealed items, command kinds, icons, multi-column menus, conditional imports | `src/bin/shell.nss`, `src/bin/imports/*.nss`, `docs/configuration/`, `docs/functions/`; pictures `screenshots/`, `docs/images/` |
| **Double Commander** | Two panes with a source and a target; flat view; queued, pausable transfers; synchronise-directories grid; multi-rename with live preview; quick filter; tab locks; stash | `inputs/gpl-pictures/doublecmd/` (pictures and `FEATURES.md` only) |
| **Explorer++** | Browser-grade tabs and two lock levels; display strip; F2 cycling; colour rules; application toolbar as drop targets; searchable options; group and sort independently | `inputs/gpl-pictures/explorerplusplus/` (pictures and `FEATURES.md` only) |

## 4. What does each job

Use the toolkit's and the language's own feature for each job. Before writing
a piece of UI, open the aether-ui example that already does it
(`ext/aether-ui/docs/guide/by-task.md`) and copy its shape.

### aether-ui

| Job | Widget / API | Example to copy |
|---|---|---|
| The window, its blocks | `window(…) { … }`, `vstack`, `hstack`, `weight`, `width`, `content_inset` | `examples/calculator`, `examples/barfill_demo`, `docs/guide/dsl-with-scope.md` |
| Sidebar \| content \| preview | `splitview("h") { … }`, `split_set_position` | `examples/split_demo`, `splithold_demo`, `splitcol_demo` |
| Tabs | `tabs() { tab("A") { … } }` | `examples/tabs_demo` |
| Details view, 100k rows | `datagrid(…) { cells() callback …; headers() callback … }` (virtualised) | `examples/datagrid_demo`, `gridfill_demo`, `dblclick_demo` |
| Simple lists, sidebar | `listbox`, `listbox_multi`, `table` + `table_sorter` | `examples/listbox_demo`, `table_demo` |
| Big plain lists | `vlist` | `examples/vlist_demo` |
| Folder tree, tree in grid | `tree`, `tree_node`, `tree_set_expanded`, `tree_on_select` | `examples/tree_demo` |
| Gallery of thumbnails | `grid`, `image_fill` ("cover"), `vg.image` | `examples/imagefill_demo`, `vg_image_demo` |
| OS icon for a file kind | `file_icon(path)`, `set_file_icon` | `examples/fileicon_demo` |
| Vector icons drawn in code | `button(…) { canvas_create(24,24) … }`, `ui.svg` | `examples/button_content_demo`, `icons_demo` |
| Commands, menus, keys | `command(label, accel, fn)`, `keymap`, `keymap_bind`, `menu_item_command` | `examples/command_demo`, `shortcut_demo`, `winmenu_demo` |
| Right-click menus | `context_menu_item(handle, label) callback { … }` | `examples/context_menu` |
| Undo | `undoable(label, do, undo)`, `undo_group` | `examples/undo_demo` |
| State the UI follows | `ui_state_s`, `bind_text`, `bind_enabled`, `computed_s`, `each_bind` | `docs/guide/state-and-binding.md`, `examples/bindings_demo`, `rbind_demo` |
| Work off the UI thread | `worker.run(|| { … }, |r| { … })` (done runs on the UI thread) | `apps/LisMusic/lis_net.ae` |
| Files dropped in | `on_file_drop` | `examples/filedrop_demo` |
| Keys typed into a view | `window_on_key`, `text_editor(…) { onkey() … }` | `examples/keyhandler_demo`, `textarea_demo` |
| Dialogs, prompts | `open_file`, `alert`, `sheet`, `prompt` | `examples/prompt_demo`, `system`, `sheet_demo` |
| Open with the default app | `open_url` | `examples/system` |
| Animation, frame clock | `on_frame`, `timer_once`, transitions | `examples/frametick_demo`, `transitions_demo` |
| Testing | `AETHER_UI_TEST_PORT`, `AETHER_UI_HEADLESS=1`, `tests/lib/uidriver.ae`, `seal_widget` | `examples/testable`, `tests/testable/`, `docs/guide/porting.md` ("Testing") |

Build with `AETHER_UI_WITH_DRIVER=1` or the app never opens its test port.

### Aether's standard library

| Job | Module |
|---|---|
| List, stat, links, rename, copy, move, trees, free space | `std.fs`: `list_dir`, `stat`, `file_stat`, `symlink`, `hard_link`, `readlink`, `rename`, `copy`, `move`, `copy_tree`, `remove_tree`, `statvfs`, `glob`, `walk`, `make_temp_dir` |
| Watching folders | `std.fs`: `watch_open`, `watch_wait`, `watch_close` |
| Paths | `std.path` |
| Background work | `std.worker`, `std.actors` (a job queue is a natural actor) |
| Archives | `std.zip`, `std.tar`, `std.zlib`, `std.zstd` |
| Search in content | `std.regex`, `std.unicode` |
| Checksums | `std.cryptography` (SHA-2 family) |
| Saving the app's own state | `std.json` (insertion order kept) |
| Times and dates | `std.time` |
| Opening a terminal or a program | `std.os.run_capture`, `os_run` (argv, no shell) |
| Tests | `std.spec` (`describe`, `it`, `assert_*`) |

`ae` reminders that bite: `state`, `match`, `message`, `send`, `reply`,
`after`, `when`, `none` are reserved (escape with backticks); a module named
like an imported one hides it; a bare call inside a builder block finds the
enclosing module's function before the builder's verb.

## 5. The builder style

Aether's `docs/closures-and-builder-dsl.md` (in https://github.com/aether-lang-dev/aether)
and aether-ui's `docs/guide/dsl-with-scope.md` are the house style: trailing
blocks, the `_ctx` implicit receiver, and `builder … with` ("configure, then
act"). Use it wherever structure is declared, and plain functions for the
model and algorithms (listing, sorting, diffing, renaming, hashing).

Three DSLs carry the app. Sketches only: shape them better if you can.

**The window** (aether-ui's own DSL):

```aether
window(app_name, 1200, 780) {
    root = vstack(0) {
        toolbar_row()
        splitview("h") {
            sidebar(places, favourites, tags, drives)
            panes_view(panes)         // one or two panes, each with tabs
            preview_pane()
        }
        status_row()
    }
}
```

**Context actions** (after Nilesoft Shell's `.nss`, as Aether blocks):

```aether
actions {
    menu("Copy path") { sep_after()
        item("Copy paths") { when_many(); run { clipboard_set(sel_paths("\n")) } }
        item(sel.path)     { when_one(); run { clipboard_set(sel.path) } }
        item(sel.ext)      { when_one(); kind(FILE); where(sel.ext != ""); run { clipboard_set(sel.ext) } }
    }
    item("Open in terminal") { kind(FOLDER | BACKGROUND); run_in_terminal(sel.dir) }
    item("Hash (SHA-256)")   { kind(FILE); find("*"); shown_with(SHIFT); run_builtin("tools.checksum") }
    modify("edit.share")     { hide() }
    modify("edit.rename")    { move_to("Edit") }
}
```

Conditions are properties on the item, AND-ed: selection count, kind,
name pattern, a `where` predicate, a modifier held when the menu opened.
Built-ins have stable ids so `modify` can rearrange them.

**The config** a user owns (`PROMPT.md` §9): the defaults are written in this
same DSL and shipped as `app/defaults.ae`; a user's `my-explorer.ae` imports
the explorer, overrides what it wants and is the entry point.

## 6. A shape for the code

A suggestion, not a rule:

```
app/
  main.ae            entry: explorer(...) { defaults } and run
  explorer/          the DSL surface: explorer(), actions, keymap, colours, columns
  model/             entries, listing, sorting (natural, multi-key), grouping, filtering, tags, layouts
  fsops/             the job queue: copy, move, trash, links, archives, checksums, clash plan, undo records
  views/             details grid, list, gallery, tree-in-grid, flat view, preview, info strip
  chrome/            sidebar, tabs, breadcrumb, location bar, status, operations panel, palette
  state, listing, tabbing, jobs, finding   what session is made of, lowest first
  renaming, syncing, packing,
  hashing, duplicates, checksums,
  comparing, keeping, inside   the power tools, worked out with no window
  dropping           files dragged from a listing, and what takes them
  copying            files and folders copied a piece at a time
  looks, glyphs      every colour, light and dark; the toolbar's pictures
  columns, sizing    which columns there are; what is in each folder
  sheets/            the windows of the power tools
  defaults.ae        the shipped configuration, in the DSL
tests/
  unit/              std.spec on model/, fsops/, tools/
  ui/                AetherUIDriver specs, one per feature
  fixtures.sh        builds folder trees under a temp dir
```

Model first, views second: every view reads a model that a unit test can
drive with no window.

## 7. Order of work

Each step ends green (`./run_tests.sh`), with screenshots looked at, a
`PROGRESS.md` entry and a commit.

Everything before this list is **done** — see §11 for what exists and what
it measured. Steps 6 (tabs), 7 (two panes), 8 (the command palette), 9
(the views: flat, tags as chips, tree-in-grid, saved layouts, list and
icon views, the gallery) and 10 (the first slice of the context actions
DSL) landed 2026-12-20 and 21. What is left, in the order to take it:

10. *(done — the first slice: conditions as data on the command, the
    modify layer fixed and applied after the built-ins exist, the user's
    own actions firing for real, the Actions menu refilled on every
    selection change, and `my-explorer.ae`. The rest of §8 — submenus,
    modifier-revealed items, per-item execution, ask and confirm, icons,
    check marks — is the next pass over the same data, and §11 says what
    the slice learned.)*
11. **Power tools** — multi-rename with a live preview, synchronise two
    folders, compare two files, find duplicates, archives, checksums,
    stash, bookmarks.
12. **The job queue and operations panel** — progress, speed, time left;
    pause, resume, cancel, reorder, numbered queues; undo for every change
    as an app-wide stack; drag and drop in; folder watching.
13. **Look and polish** — dark/light, the theme editor, the animations
    that explain something, and the last 10%.

## 8. Testing

- **AetherUIDriver** (in aether-ui): the app built with
  `AETHER_UI_WITH_DRIVER=1` and run with `AETHER_UI_TEST_PORT=<port>
  AETHER_UI_HEADLESS=1` serves `/widgets`, `/widget/{id}/click`,
  `set_text`, `toggle`, `drag`, `/state/{id}`, `/prompts/answer` and more.
  Specs in Aether use `ext/aether-ui/tests/lib/uidriver.ae`. One spec per
  feature, written against fixture folders.
- **Unit tests** with `std.spec` for everything under `model/`, `fsops/` and
  `tools/`, which need no window.
- **Fixtures:** `tests/fixtures.sh` builds trees under a temp dir (the
  small one for the UI specs, `big` for the performance ones): mixed kinds,
  unicode and emoji names, very long names, symlinks (and a loop), hidden
  files, folders with spaces in their names, a 100,000-file folder. No test
  touches the real home folder, trash or settings. The unit specs build
  their own trees in Aether with `fs.make_temp_dir`.
- **A test must have failed to count:** break the feature, watch the spec go
  red, put it back.
- **Feature checklist:** FileManagerNet's 87 end-to-end tests
  (`inputs/FileManagerNet/tests/FileManagerNet.E2ETests`) are a good list of
  behaviours worth a spec each.
- **Screenshots:** the driver's screenshot route, or the OS's, light and
  dark, saved under `shots/<step>/`.

## 9. Known gaps (start `GAPS.md` with these)

Found while planning; check each again, the toolkit moves fast:

- **Move to trash** and restore: not in `std.fs` or aether-ui. On macOS it
  is an AppKit call, on Linux the freedesktop trash spec (implementable in
  Aether over `std.fs`), on Windows a shell call.
- **Dragging files out** to other apps, and **files on the clipboard**
  (copy in the app, paste in Finder): `on_file_drop` takes files in; nothing
  sends them out.
- **Extended attributes** (where tags could live on disk): none in `std.fs`;
  keep tags in the app's own state keyed by path, updated by the app's own
  moves and renames.
- **Image decoding** for thumbnails beyond PNG (JPEG, WebP, HEIC): check what
  `vg.image` decodes.
- **Reveal in Finder/Files** and **open with a chosen app**: `open_url` opens
  with the default app only.
- **The native shell context menu** (Windows Explorer's, Finder's services):
  out of scope; the actions DSL is the app's own menu.
- Volume list and mount events (drives coming and going).

## 10. Done means

All of `PROMPT.md`, on macOS first, then Linux (GTK4), then Windows if a
machine is available; every feature with a spec; `./run_tests.sh` green;
`PROGRESS.md` with screenshots of every view in light and dark; `GAPS.md`
with every gap and its smallest fix; `NOTICE` crediting what was carried
over from the MIT inputs.

## 11. State of play — read this first when resuming

Written 2026-12-19 after the first working sessions; brought up to date
2026-12-21 after step 10 (the first slice of the actions DSL).
`PROGRESS.md` has the pictures and `GAPS.md` the toolkit's shortfalls;
this is the part that is not in either and would otherwise be paid for
twice.

### What exists

`app/` holds the explorer in nine modules, `./run_tests.sh` is green
(125 unit specs over `model`, `fsops`, `search`, `tabs`, `appstate`, the
layouts and the actions' conditions; 89 driver specs over the real
window), and `./build.sh && ./run.sh` opens it.

- `app/model` — listing, natural sort, several sort keys, grouping,
  filtering, colour rules. No window in it; the unit specs drive it with no
  widget existing.
- `app/session` — what the app holds and every way it changes: two panes
  over one `Shared`, the tabs of each, the view mode, the saved layouts,
  the tags. The listing runs on a worker and paints twice: names first,
  then sizes and order.
- `app/views` — the virtualised details grid, in its three column shapes
  (details, list, icons) and its tree rows; the gallery of thumbnails; the
  preview pane. The grid is the one widget every view reads through.
- `app/fsops` — the plan-then-write rule: nothing is written until the whole
  batch has been checked, and a clash asks once for the batch.
- `app/search` — the search engine: criteria, the filters, and the slice
  that walks a budget of time per call. No window in it, and no thread of
  its own: the session chains slices through `ui.background`, and each
  slice's completion — on the UI thread — drains the matches, repaints and
  posts the next slice. That is the only shape the worker contract allows
  (one ptr in, one ptr out), and it is what makes results stream.
- `app/tabs` — the tab collection: what a tab holds while it is not on the
  screen, and the rules about closing, pinning, locking and dragging.
  Data and nothing else — no widget, no disk, no thread — so its unit spec
  drives the whole collection with no window existing.
- `app/appstate` — the app's own state file: the tabs that were open, the
  closed stack, the named sets. JSON over `std.json`, forgiving on the way
  in: a file that will not parse is reported and ignored, never fatal.
- `app/explorer` — the window, commands, keys, menus (including the
  Actions menu, refilled from the selection on a tick), breadcrumb, tab
  strip, rename row, name row, clash sheet, search bar, command palette,
  all declared in one trailing block. A pane is built by `build_pane`,
  called twice, so the window is written once.
- `app/main.ae` — the shipped defaults, in the same language a user writes.

Two decisions worth remembering: search results are the session's `folder`
itself while they are on screen (the browse folder is kept aside in
`browse_folder`), which is why results sort, filter and act like any folder
for free; and a search that is running is abandoned, not awaited, by
anything that changes what is on screen — the slice chain checks the app's
state on every delivery and walks away.

What step 10 landed, and what step 11 inherits from it:

- **Conditions live on the command as data.** `Cmd` carries `cond`
  (0 any, 1 none, 2 one, 4 many), `cond_kind` ("" / file / folder /
  alias / "?" for a kind nothing can be) and `cond_find` (a glob).
  `action_when(id, count, kind, find)` sets them by stable id, on a
  built-in or on the user's; `apply_mods` runs what the config recorded
  after `declare_commands`; `cmd_ok` ANDs the three against the session's
  `selected_count`, `selected_kind` and `all_selected_match`. Submenus,
  modifier-revealed items, per-item execution, ask and confirm, icons and
  check marks are the next pass over the same data — and the flat-DSL
  constraint (a nested block cannot see the enclosing context) still
  shapes how they are written. Submenus also wait on the toolkit: a menu
  cannot hold a menu (GAPS.md), so `menu_item_menu` is part of that pass.
- **The modify layer was broken on built-ins and is fixed.** The builder
  runs a config's block BEFORE its body, so `hide_action` and friends
  scanning the command list at call time found no built-ins to change —
  a silent no-op behind a documented example. They now record; `apply_mods`
  applies after `declare_commands`, before `register_user_actions` (so a
  hidden user action never gets a handle).
- **User actions run for real.** `action(...)` used to add a row nothing
  read; `register_user_actions` makes each one a command (palette, keymap,
  menus), and `run_user_action` fills `${sel.path}`, `${sel.name}`,
  `${sel.ext}`, `${sel.dir}` and runs the kind: "terminal" through
  AppleScript (macOS only, GAPS.md), anything else through the shell. It
  is started with `spawn_detached` and let go.
- **The Actions menu is the one menu that is rebuilt.** `menu_clear` plus
  a refill, on a 150 ms tick reading a dirty flag every selection change
  sets (`App.actions_dirty`, set in `set_selected`, `clear_selection`,
  `grow_selection`, `tab_install`, `shell_set_active`). The earlier note
  here — "the toolkit has no way to remove an item from a built menu" —
  was wrong: `menu_clear` exists and works on a menu bar menu. The other
  menus stay built once; only the selection-shaped one refills.
- **Right-click menus are still a no-op stub on AppKit and Win32**
  (GAPS.md), so the whole §8 surface arrives through the menu bar. The
  Actions menu sits between Edit and Tools for that reason.
- **The palette is still the model for "any action by name"**, and it now
  lists the user's own actions too, keys and all.

Measured, not asserted: a folder of 102,000 files lists in 6 ms, stats in
141 ms, and builds its whole sorted view in 168 ms; the same folder is
searched end to end in 65 ms.

### The language, and the toolkit, as they actually are

Each of these cost real time. They are here so the next session does not
re-learn them.

- **In-block words must be called bare**, from a selective import
  (`import ui (height, weight, width, …)`). The dotted `ui.height(40)`
  inside a block behaved inconsistently and once quietly sized nothing,
  which ballooned a toolbar to half the window.
- **`height(n)` and `weight(n)` in the same block fight, and weight
  wins.** A fixed-height bar takes `height`, not both.
- **A widget made inside a plain function called from a builder block comes
  back unattached.** `datagrid()` survives this because it builds its own
  container; a bare `vstack()` in a helper does not. Build every pane in
  the caller's own block.
- **`splitview` takes two panes well and a third badly**: the third child
  reads back at zero width however wide it asks to be. Nest split views
  instead.
- **A value struct has no declaration form.** `x: Entry` is a parse error;
  write `x = Entry { field: value, … }`. Arrays of struct *pointers*
  (`[]*Entry`) are not a type at all and cannot be a struct field; `T[]` of
  value structs can. Collections of pointers go in a `std.list` behind a
  `ptr` field.
- **The borrow checker refuses a borrowed `ptr` parameter stored into a
  value struct inside an array**, and refuses a closure marked `@keep`
  passed where `fn` borrows. Workarounds that work: store into a *heap*
  struct, keep handles in a `std.list`, or carry a handle as the number it
  is. A `ptr` cannot be cast to or from `int`.
- **A bare `ptr` parameter that a `@keep` closure captures must itself be
  declared `@keep ptr`** (E0902 says so); a typed pointer like `*App`
  captures without complaint. And a bare `ptr` has no fields — cast it to
  its struct at the top of the function (`x = s as *Search`) and work
  through that.
- **A closure cannot see the local it is inside declaring**: inside a
  widget block, a button's callback must reference the app's field
  (`app.res_bar`), not the local being assigned (`resbar`) — E0300. The
  rename bar already worked this way; the search bar does too.
- **An int constant expression over 2^31 wraps at runtime** — the compiler
  warns (W1003) and the value is 0: `1024 * 1024 * 1024 * 1024` is not a
  terabyte. Declare a `long` local and multiply through that.
- **There is no ternary.** Conditions must be boolean: `if x == 1 { }`, not
  `if x { }`. `string.contains`, `string.equals`, `fs.exists` and friends
  all return int.
- **`string.concat` takes two arguments.** For more, use `"${a}${b}"`.
- **A closure captures a loop variable by value**, one binding per
  iteration — so building widgets in a loop with a callback per row is
  safe. Closures capture ordinary locals by reference.
- **Module-level mutable variables are not allowed.** State lives in a heap
  struct passed explicitly, which is what `session.App` is.
- **A plain function taking `_ctx` cannot take its own trailing block**
  ("a block setter, not a node builder"), and a `builder … with` factory is
  zero-arg, so nested config blocks cannot see the enclosing context. The
  config DSL is flat for that reason; it is noted in GAPS.md.
- **`list.get_raw` returns a `ptr`**; for strings use `list.get_string`,
  which returns `(string, string)`.
- **`std.spec`'s `assert_eq` is int-only**; strings take `assert_str_eq`.
  `skip_it(desc, reason, test_fn)` marks a case blocked by a known gap
  without deleting it.
- **stdout is fully buffered when redirected**, so a `println` in a GUI
  program never reaches a log file before the process is killed. Debug by
  reading the driver's `/widgets`, not by printing.
- **`state` is a reserved word**, and so is a module named for it: a
  module called `state` has to be escaped as `` `state` `` at every use.
  The app's state file is `app/appstate` for that reason.
- **`make([][]string, n)` does not exist** — an array of arrays of value
  structs cannot be made, only `T[]` of one `T`. A set of path lists is
  held flat with a count per set, and the accessors hide the flatness.
- **A local declared inside a builder block is not visible outside it**,
  the same rule as a closure not seeing the local it is inside declaring.
  A handle a later statement needs goes on the app (`app.tab_strip`), not
  into a local.
- **`each_update` and `reorderable` return nothing**; assigning their
  result is a compile error (E0200). Call them as statements.
- **The driver can drive a reorderable child**: `POST /widget/{id}/drag?x=
  &y=&dx=&dy=` presses at (x, y) inside the child and releases (dx, dy)
  away, and the gap the toolkit computes counts the stack's CHILDREN. The
  geometry must be the children's, not a leaf inside one — mixing the two
  puts the release in the wrong gap and the drag moves nothing.
- **`POST /widget/{id}/submit` is Return in a text field**, which is how a
  spec commits a bound field's `onsubmit`.
- **A view is state.** A spec that shares one running app with the specs
  that toggle the tree, the flat view and the layouts is testing whatever
  they left behind — by the time such a spec's first assertion ran, the app
  was in a state none of them had left on purpose. View specs live in their
  own file, and so get their own app. This cost a red suite before it was
  understood, and the fix was the file, not the app.
- **A hidden pane keeps its geometry and reports `visible: true`.** "What
  is on the screen" is a question about the parent chain, not the widget:
  the specs walk it in `shown_raw`, and a spec that reads one widget's
  `visible` reads a lie.
- **The spec process needs the environment too.** `run_tests.sh` exports
  `EXPLORER_START` and a fresh `GROVE_STATE` to the spec as well as to the
  app: a spec that renames a fixture file is renaming it for the specs that
  run after it, and a spec that reads the state file needs to know where it
  is.
- **A closure made inside a function captures its own parameters**, by
  reference; one that must outlive the call — a timer, a tick — is made
  where its captures live, in `run_explorer`, and not inside the function
  that starts it.
- **`ui.command_fire` on a handle that is not there is a segfault.** Check
  the handle before firing a command by it; a palette that crashes the app
  on Return is worse than one that does nothing.
- **A bounds check that rejects the new mode is a silent no-op**: the
  gallery's first failure was `set_view_mode` returning early on mode 3,
  and every symptom downstream of that looked like the gallery's fault.
- **`datagrid_hide_col(g, c, 0)` un-hides as well as hides**, and
  `datagrid_widget(g)` is how a grid handle becomes a widget handle that
  `set_hidden` will take.
- **The driver cannot type a printable key into a field** (GAPS.md), so a
  list that narrows as you type narrows on a slow tick as well as on the
  field's own key — which is what makes it testable, and is commented as
  such where it is.
- **The builder runs a config's trailing block BEFORE its body.** A word
  that changes a built-in cannot scan the command list where it is called
  — the built-ins are not in it yet. Record and apply later; that is what
  `apply_mods` is, and what the broken `hide_action` was not.
- **`GET /menus` lists a menu where its FIRST item was added, not by
  handle order** — and a menu that is cleared and refilled (the Actions
  menu, on every selection change) therefore comes LAST, always. A spec
  that finds a dynamic menu by an item it shares with a static one gets
  the static one; the last record is the rebuilt one.
- **A grid cell found by its text alone is not a grid cell**: the
  breadcrumb sits at the same x the grid starts at, and a hidden pane
  keeps geometry. Filter by the grid's x AND y rectangle, and pick the
  grid by area when more than one reports a width.
- **`ae run` on a spec that calls `session.rebuild` links the UI backend
  and fails** — rebuild reaches into the grid, and a window-less spec has
  nothing to link it against. Build rows with `model.build_rows` and size
  `sel` by hand; the conditions read the rows, not the widget.
- **`std.os`'s `exec` and `run_capture` wait for the child**; use
  `spawn_detached` from anything on the UI thread.
- **`ui.set_text` does nothing to a button on macOS**: a caption that
  changes wants `ui.set_button_label`.
- **The toolkit's `build.sh` links contrib libraries by what it finds
  importing them under the SOURCE's directory** — a source at the repo
  root drags in `ext/aether-ui`'s video_frame and the link line asks for
  FFmpeg. `build.sh` here stages the entry under `build/.entry` first, so
  the check sees the entry and nothing else; imports resolve from
  `AETHER_LIB_DIR`, so the copy loses nothing.
- **The toolkit's `build.sh` leaves the driver out unless
  `AETHER_UI_WITH_DRIVER=1` is set at build time** (8465384d, after
  c1537a4c): a build without it starts fine and never opens its test
  port, and every driver spec fails with nothing listening. Our
  `build.sh` exports it; the comment that said "the driver is always
  linked" went with the pin move.
- **A filling grid fills its container, not its root**: `datagrid(0,…)`'s
  container takes the region and the grid's root inside it stays at
  header-plus-rows — measured at c1537a4c and at 6c5d9bbe, in one pane,
  two, and two with the preview (GAPS.md). `datagrid_fit_height` is for a
  grid of a fixed row count; passing it the PANE's height — toolbar and
  banner included — made the grid 72 px taller than its room and clipped,
  which was the app's own bug and is gone.
- **A menu bar with a menu titled "Edit" keeps it, and the standard
  macOS Edit menu is not added** (101f307d): the text fields therefore
  have no platform Command-C/-V/-X/-A, and the app's own commands on
  those keys act on files, not text (GAPS.md). Renaming our menu is not
  the answer; the merge or the focused-view keys are.

### Where the tests live and how to run them

`./run_tests.sh unit` runs every `tests/unit/spec_*.ae` — `spec_model`,
`spec_fsops`, `spec_search`, `spec_tabs`, `spec_appstate`, `spec_layout`,
`spec_actions`; `./run_tests.sh ui` builds the app when any source is
newer than the binary, makes a fixture with `tests/fixtures.sh`, starts it
headless on a free port with a fresh `GROVE_STATE` per spec and runs every
`tests/ui/spec_*.ae` against it — `spec_window`, `spec_search`,
`spec_tabs`, `spec_panes`, `spec_palette`, `spec_views`, `spec_viewmodes`,
`spec_gallery`, `spec_actions`, `spec_safety`, `spec_jobs`, `spec_tools`,
`spec_folders`, `spec_hashes`, `spec_compare`,
`spec_shelves`, `spec_inside`, `spec_selection`, `spec_dropping`, `spec_queue`, `spec_columns`, `spec_looks`.
`./run_tests.sh` runs both, eight specs at a time (`GROVE_JOBS`);
`./run_tests.sh ui jobs` runs the ones with that in the name.
`tools/shot.sh <name> [ENV=VAL …]` screenshots the real window into
`shots/`; a picture that takes doing has a script at
`tools/shots/<name>.sh` that the shot runs first, with the port as `$1`,
so it is reproducible from the repo rather than from whatever was clicked.

Two things the harness got wrong and now gets right, because each cost a
false green: `run_tests.sh ui` used to rebuild only when the binary was
MISSING, so a changed app was tested as the binary that was already
there; and every spec now runs against a fresh `GROVE_STATE`, because the
app writes its tabs to one and a second run would otherwise open the first
run's tabs.

One driver spec is skipped on purpose — the grid-filling gap in GAPS.md —
so that closing the gap is a one-word edit and not a test to write again.
A unit spec was checked by breaking the natural-order comparator and
watching four cases go red; do the same for anything new before trusting
it.
