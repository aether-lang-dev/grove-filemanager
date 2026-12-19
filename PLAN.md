# Planning: a file explorer in Aether and aether-ui

`PROMPT.md` is the target: what the explorer must do and feel like. This
document is how to get there: what each input is good for, what you may take
from it, which aether-ui widget or Aether module does each job, how to shape
the code in the builder style, the order to build in, how to test, and what
is known to be missing.

Set up on 2026-12-19. Aether 0.989.0 is installed (`ae version`; 0.998.0 is
out, `ae upgrade` installs it). aether-ui is the submodule `ext/aether-ui`
(https://github.com/aether-lang-dev/aether-ui, pinned at c1537a4c).

## 1. The folder

```
PROMPT.md        the target (the one prompt)
PLAN.md          this
LICENSE          MIT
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
  tools/             multi-rename, sync, compare, duplicates, search
  defaults.ae        the shipped configuration, in the DSL
tests/
  unit/              std.spec on model/, fsops/, tools/
  ui/                AetherUIDriver specs, one per feature
  fixtures.ae        builds folder trees under a temp dir
```

Model first, views second: every view reads a model that a unit test can
drive with no window.

## 7. Order of work

Each step ends green (`./run_tests.sh`), with screenshots looked at, a
`PROGRESS.md` entry and a commit.

1. **Skeleton:** build scripts, an empty window through the DSL, the driver
   armed, one spec that finds the window, `EXPLORER_START` honoured.
2. **One folder, one view:** listing on a worker, the details datagrid,
   natural sort, folders first, open on Enter/double-click, up/back/forward.
   Fixture of 100,000 files: first rows < 100 ms.
3. **Chrome:** sidebar, breadcrumb with menus and "…", editable location,
   status bar, tabs with restore.
4. **Commands and keys:** every action a command, the keymap, the menus, the
   command palette, type-ahead and type-to-filter.
5. **File operations:** new, rename (F2 cycling), copy, move, trash, the clash
   plan, the job queue and operations panel, undo, drag and drop, watching.
6. **Views:** columns, multi-sort, group, list, icons, gallery, tree in grid,
   flat view, colour rules, tags, per-folder layouts, hidden toggle.
7. **Context actions DSL** and **config is code**: `defaults.ae`, a sample
   `my-explorer.ae`, `modify`.
8. **Two panes:** source and target, the pane keys.
9. **Previews:** images, text with encodings, Markdown, hex, info strip.
10. **Search:** streaming, content, results as a tab, saved searches.
11. **Power tools:** multi-rename, sync, compare, duplicates, archives,
    checksums, stash, bookmarks, tab sets.
12. **Look and polish:** dark/light, theme editor, animations, the last 10%.

## 8. Testing

- **AetherUIDriver** (in aether-ui): the app built with
  `AETHER_UI_WITH_DRIVER=1` and run with `AETHER_UI_TEST_PORT=<port>
  AETHER_UI_HEADLESS=1` serves `/widgets`, `/widget/{id}/click`,
  `set_text`, `toggle`, `drag`, `/state/{id}`, `/prompts/answer` and more.
  Specs in Aether use `ext/aether-ui/tests/lib/uidriver.ae`. One spec per
  feature, written against fixture folders.
- **Unit tests** with `std.spec` for everything under `model/`, `fsops/` and
  `tools/`, which need no window.
- **Fixtures:** `tests/fixtures.ae` builds trees under `make_temp_dir`:
  mixed kinds, unicode and emoji names, very long names, symlinks (and a
  loop), hidden files, a 100,000-file folder, an unreadable folder, nested
  archives. No test touches the real home folder, trash or settings.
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
