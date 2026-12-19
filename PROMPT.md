# THE FILE EXPLORER — the one prompt for the team

Build the best desktop file explorer you can, **in Aether with aether-ui**: a native app (AppKit on macOS, GTK4 on Linux and FreeBSD, Win32 on Windows) that opens instantly, stays smooth in a folder of 100,000 files, never loses anyone's data, and is a pleasure to drive from the keyboard or the mouse. Six projects came before it (listed in `PLAN.md`, with pictures and notes in `inputs/`). This prompt lists the best of what they offer. Your explorer should have all of it and be better than each of them: faster, calmer, safer, and more yours to shape.

You decide the app's name, the layout details, the look and the code structure. Everything below is the target; how you get there is up to you. Read `PLAN.md` before you start: it maps each feature to the aether-ui widget or Aether module that does the job, says what each input is good for, and says what you may and may not take from them.

## 1. The feeling

A quiet, fast, native window. Folders open before you finish the click. Nothing blocks: a slow network folder, a huge copy, a deep search all happen beside you, and you can keep working. The app explains itself: every action has a name, a key and a place in a menu, and you can find any of them by typing. It is safe: deleting goes to the trash, a clash asks once for the whole batch, and everything can be undone. And it is **yours**: the menus, keys, columns, colours and start folders are written in a short Aether file you own, and the app is built from that file.

## 2. The window

- **Sidebar:** places (home, desktop, documents, downloads), favourites you can reorder by dragging and group into folders, tags, and drives and volumes with a used/free bar each. Collapsible.
- **Tabs** like a browser's: middle-click or Cmd/Ctrl-click a folder opens it in a background tab, with Shift in the foreground; drag tabs to reorder; close, reopen closed, duplicate, rename and pin tabs. Two lock levels: a tab that cannot be closed, and one whose folder is frozen too (a home tab). Tabs and their folders come back when the app restarts. Named tab sets you can save and switch between.
- **Two panes on demand:** one key splits the window into left and right panes, each with its own tabs. In two-pane mode the other pane is the target: copy and move go "over there" with one key, and you can swap panes, make target equal source, or send the folder under the cursor across.
- **Location bar:** a breadcrumb where each segment is a button with a menu of its sibling folders and a drop target. Long paths fold their middle into "…". A click on empty space, or a key, turns it into an editable path with completion, `~` and environment variables.
- **A preview pane** (toggle) and a **status bar** (items, selection size, free space, background jobs).
- **An operations panel** that slides up while copies, moves, deletes, archives or searches run.

## 3. Seeing files

- **Details view** that is the heart of the app: columns for name, size, kind, modified, created, extension, permissions, tags and, filled in the background, folder size. Show, hide, reorder and resize columns; widths remembered.
- **Sorting:** natural sort ("file2" before "file10"), folders first or mixed, and **several sort keys** (Shift-click a header adds one). **Group** by kind, date, size band or tag, **independently** of sort: group by kind, sort by date inside each group.
- **List and icon views**, and a **gallery** of thumbnails at four sizes for images.
- **Tree in the grid:** expand a folder in place in the details view; a key expands everything to depth 1–5.
- **Flat view:** one toggle shows every file in this folder and all below it in one sortable list, ready to select by type and act on.
- **Colour rules:** an ordered list of patterns and attributes that colour rows (logs grey, images teal, hidden dim). Folder colours and **tags** (name, colour) shown as small chips, kept when files are renamed or moved inside the app.
- **Saved layouts per folder:** sort, group, columns and view for a folder, optionally inherited by its subfolders, applied whenever you visit.
- Hidden files toggle, friendly dates ("yesterday 14:02"), size units you choose.

## 4. Moving fast

- **Type to filter:** typing in a folder narrows the list as you type, fuzzy by default, with toggles for match start, match end, case and accents. Esc clears.
- **Search:** recursive, streaming results as they arrive, cancellable, by name pattern, size, date, kind and **content** (text, regex, an encoding). Results open as a tab you can sort, filter and act on like any folder. Saved searches.
- **Everything is a named command:** open, copy, new folder, toggle hidden, split panes… each has a name, an optional key and a place in the menus. A **command palette** (Cmd/Ctrl+Shift+P) runs any command by typing part of its name. Keys are rebindable at runtime and the menus show the key bound now.
- **Navigation keys:** back, forward, up, history menus, mouse buttons 4 and 5, Enter opens, Backspace goes up, a key focuses the location bar, Home/End, page keys, type-ahead to jump to a name.
- **F2 renames in place**, and pressing F2 again moves the highlight from the name, to the extension, to the whole name.
- **Selection power:** select or deselect by wildcard, invert, select all of the same kind, save and restore a selection, and a **stash**: a basket you drop files into from many folders, then act on together.

## 5. File operations

- New file, new folder, rename, copy, cut, paste, duplicate, copy to / move to a folder you pick, links (symbolic and hard), copy path in several forms.
- **Delete goes to the trash**; permanent delete asks first. Restore from the trash.
- **Clash check before anything is written:** the whole batch is checked first, and one prompt offers Replace, Skip or Keep both ("name (1)") with "do this for the rest".
- **A queue for long work:** copies and moves show progress, speed and time left; they can be paused, resumed, cancelled and reordered, and put in numbered queues so they run one after another instead of fighting over the disk.
- **Undo** for every change the app makes (rename, move, copy, new, trash), as an app-wide stack; a multi-file operation is one undo step.
- **Drag and drop** inside the app, between panes and tabs, onto breadcrumb segments, sidebar entries and tabs; files dropped in from other apps.
- **Archives:** browse zip and tar as if they were folders; create and extract them as background jobs, guarded against paths that escape the destination.
- **Checksums** (SHA-256 and friends) for a file or a selection, and verify against a checksum file.

## 6. Power tools

- **Multi-rename with a live preview:** a pattern of tokens (name, extension, counter with start, step and width, date, parent folder) plus find-and-replace with regex and case changes; a grid shows every old and new name as you type, clashes highlighted; presets saved; one undo step.
- **Synchronise two folders:** compare left and right by name, size, date or content; each row shows which side is newer, the same, different or missing; flip a row's direction or mark it to delete, then apply all at once as a queued job.
- **Compare two files** side by side with the differences marked and next/previous difference keys.
- **Find duplicates** by size, then by content hash.
- **Bookmarks** for folders and for whole tab sets.

## 7. Previews

- **Images:** zoom (to fit, 1:1, 5%–1600%), pan, rotate 90°, flip, a checkerboard behind transparency, keys `+ - 0 1 r f`.
- **Text and code:** line numbers, up to a few MB; the **encoding guessed** (byte-order mark, UTF-16, strict UTF-8, then the common legacy encodings) with a menu to choose another, remembered per extension.
- **Markdown** rendered, with a Preview/Source switch.
- **Hex** view for anything else.
- An **information strip** for the selection: a large thumbnail or icon, kind, size, dates, permissions, tags; for several files, their count and total size.

## 8. Context actions, as a DSL

Right-click menus are built from a block-structured description in Aether, in the spirit of Nilesoft Shell's config language but as real Aether trailing blocks (see `PLAN.md` §5 for the shape):

- Menus, items, separators, submenus, and items that appear only when their conditions hold: **what is selected** (nothing, one, many), **what kind** it is (file, folder, drive, archive, trash, background), **name patterns** (`*.md`, `.dll|.so|.dylib`), and any boolean expression over the selection.
- Items revealed only while a modifier key is held when the menu opens.
- Every built-in action has a stable id; a **modify** layer hides, moves, renames or regroups built-in items by id without rewriting them.
- Item kinds: a built-in command; an external program with arguments built from the selection; a command in a terminal; run once per selected item or once for all; ask for a value first; confirm first.
- Icons (vector symbols drawn in code, or the OS icon for a kind of file), a key hint on the right, check marks bound to live state.

## 9. Config is code

The app's defaults are written in the same DSL a user writes. A user's configuration is **an Aether file they own**, for example `my-explorer.ae`, that imports the explorer, declares its context actions, keymap, columns, colour rules, tags, theme, sidebar and start folders in trailing blocks, and is the program's entry point:

```aether
import explorer (*)

main() {
    explorer("Files") {
        start_in("~/Projects")
        keymap { bind("Cmd+Shift+H", "view.toggle_hidden") }
        colours { rule("*.log") { dim() } }
        actions {
            menu("Open in") {
                item("Terminal") { run_in_terminal("cd ${sel.dir}") }
            }
        }
    }
}
```

`ae run my-explorer.ae` (or a built binary) starts it. There is no YAML, JSON or INI settings file for anything a user would write by hand. Settings the app changes itself (window size, column widths, last tabs) are saved by the app to its own state file.

## 10. Look

- Native, calm and modern. Follows the system's light or dark mode, with a theme editor for the accent, the row colours and the folder and tag colours.
- Dense where it should be (details rows), generous where it helps (gallery, preview). Rows line up perfectly; nothing jitters when a folder refreshes.
- Small animations only where they explain something: a panel sliding, a progress bar, a drop target lighting up.
- From any window size, ask: does this look like the best file manager on this platform?

## 11. Fast and safe

- A folder of **100,000 files** shows its first rows within 100 ms and is fully sorted within 1 s; scrolling never stutters (virtualised lists, listing on a worker, results streamed in).
- Icons and thumbnails cached with a size cap; folder sizes and searches run on workers and never block the window.
- **Live:** folders refresh when the disk changes (watched), keeping the selection and the scroll position.
- **Never lose data:** trash by default; no operation overwrites without the clash prompt; copies are verified by size; a failed move leaves the source where it was; archive extraction refuses paths that escape the destination.
- Destructive buttons the test driver must never press (empty trash) are sealed with `seal_widget`.

## 12. Testing

- Every feature has an **AetherUIDriver spec** (aether-ui's built-in HTTP test server, `tests/lib/uidriver.ae` in aether-ui) that drives the real app headless (`AETHER_UI_HEADLESS=1`), and the model underneath has `std.spec` unit tests.
- Tests build their own folders under a temporary directory and never read or change the user's real home folder, trash or settings.
- `./run_tests.sh` runs everything; it is green before every commit.
- Each step ends with **screenshots** of the real window (light and dark) that you look at. A step whose tests pass but which looks wrong is not done.

## 13. Technical rules

- **Aether and aether-ui only.** No C, Rust, Python, JavaScript or other languages in the app; no other libraries; no asset files (icons are vector symbols drawn in code, or the OS's own icons through `file_icon`).
- When Aether or aether-ui lacks something (for example moving a file to the trash, or dragging files out to other apps), **do not work around it with C**: write it up in `GAPS.md` (what is missing, the smallest API that would do, where you would call it) and design the feature so it lights up when the gap is filled.
- The **builder style** of Aether's `docs/closures-and-builder-dsl.md` and aether-ui's `docs/guide/dsl-with-scope.md` everywhere structure is declared: the window, the menus, the actions, the keymap, the columns, the config. Plain functions for the model and the algorithms.
- **MIT licence.** Read the licence rules in `PLAN.md` §2 before using any input. The GPL inputs are pictures and descriptions only.
- The app lives in `app/`. `./build.sh` builds it, `./run.sh` runs it, `./run_tests.sh` tests it. Keep `PROGRESS.md` (what works, with screenshots) and `GAPS.md` current, and commit after every working step.
- A debug start through environment variables (for example `EXPLORER_START=/tmp/fixture`, `EXPLORER_DEMO=gallery`) so any screen can be reached and screenshotted without clicking.
