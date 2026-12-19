# The inputs

Six file managers came before this one. Four are MIT and are here as git
submodules; two are GPL and are here only as pictures and notes (see
`gpl-pictures/README.md`). Read `PLAN.md` §2, the licence rules, first.
Paths below are relative to `inputs/`. Pictures not in git come from
`./fetch-pictures.sh`.

## EdenExplorer (MIT, Matthew Tucciarone)

Rust 2024 with egui (immediate mode), Windows 10/11 only, about 33k lines.
`src/core/` (settings, plugins, i18n, sorting, fuzzy text, tabs),
`src/gui/windows/containers/` (item viewer, tabs, sidebar, tags, top bar,
split panes), `src/platform/windows/` (NT directory reads, watcher, shell
file operations, recycle bin, thumbnails, drag and drop, portable devices),
a Lua plugin host as a separate process (`src/bin/eden_plugin_host.rs`,
`src/plugin_protocol.rs`).

- Tabs that load independently, pin, open in the background and come back
  on launch; split panes; sidebar favourites reordered by dragging.
- Breadcrumb that is also an editable path, with environment variables and
  pseudo-paths; files can be dropped on breadcrumb segments and tabs.
- Details view: columns hidden, shown, fitted and reordered; **multi-key
  sort** (Shift-click adds a key, Ctrl-click removes one), all remembered.
  Gallery view with four thumbnail sizes.
- **Tags and folder colours** as chips in a Tags column.
- **Folder size ("Usage") column** filled in the background
  (`docs/DIRECTORY_SIZE_ALGORITHM.md`).
- Live fuzzy filter as you type; plugin search providers whose results
  open as virtual tabs (`plugins/everything/`, `PLUGINS.md`).
- Dark/light, a palette editor, any system font.
- Streamed listing, virtualised rows, LRU thumbnail cache, folders watched.
- Tests: `tests/unit/*.rs`, `tests/integration/plugin_host.rs`.
- Pictures: `featureslist.png`, `appcomparison.png` (against FilePilot,
  Explorer, Files), `demo.gif`.

## FileManagerNet (MIT, FileManagerNet contributors)

An ASP.NET Core control for the web: C# server, vanilla JavaScript client
(`src/FileManagerNet/wwwroot/js/fmnet.js`, `fmnet.ui.js`), about 12k lines,
an Explorer-style ribbon.

- Lazy folder tree; one-line path bar whose long breadcrumbs fold their
  middle into a "…" menu; several named roots under a virtual root.
- Seven layouts (four icon sizes, list, details, tiles); navigation,
  preview and details panes; everything remembered per instance.
- **Clash check for the whole batch before writing:** Cancel, Keep both
  ("name (1)"), Replace (`fmnet.ui.js` ~698).
- Rubber-band selection, drag to move onto rows, tree nodes or breadcrumb
  segments, guarded against dropping a folder into itself.
- Zip and tar creation and extraction as background jobs with a progress
  dialog that can go to the background; zip-slip guarded.
- **Text preview with encoding detection:** byte-order mark, UTF-16 by NUL
  pattern, strict UTF-8, then scored legacy encodings; 30 to choose from;
  the manual choice remembered per extension (`fmnet.ui.js` ~1597–1730).
- **Image viewer:** 5–1600% zoom, pan, rotate, flip, checkerboard, keys
  `+ - 0 1 r f` (`fmnet.ui.js` ~1397). Safe Markdown with Preview/Source
  (~990–1220). Video and audio with seeking; PDF.
- Folder access rules (read-only, quotas, deny) with inheritance
  (`Services/AccessControlResolver.cs`).
- Virtual scrolling past 300 items; simultaneous listings of one folder
  share one disk scan (`Services/DirectoryListingCache.cs`).
- Tests: 87 Playwright end-to-end tests over ~1,200 seeded files
  (`tests/FileManagerNet.E2ETests`): a good checklist of behaviours.
- Pictures: `docs/screenshots/01-home.png`, `02-roots.png`, `03-multi.png`.

## FileExplorer (MIT, Ömer Yanar)

C# WPF on .NET Framework 4.8, Windows, about 23k lines, **built on
DevExpress (commercial)**: its grid features are DevExpress's, so take the
ideas, not code. Its own logic is in `FileExplorer/FileExplorer/`.

- Tabs (middle-click, drag a tab out to a new window), breadcrumb that
  turns into a path, Quick Access, sessions restored, tray icon.
- **Combined view:** the details grid is also a tree; expand subfolders in
  place; Ctrl+1..5 expands to that depth.
- Extra columns from media metadata; **computed columns from formulas**.
- Sort, group, spreadsheet-style column filters, a filter builder with
  AND/OR groups, conditional formatting.
- **Saved layouts per folder** (sort, group, filter, columns), optionally
  inherited by subfolders (`Persistence/FolderLayout.cs`).
- **Tags** with name, colour and icon that survive renames and moves
  (`Core/TagManager.cs`).
- **One expression language** for computed columns, batch rename and menu
  item arguments (`Core/CustomFunctions.cs`, `Persistence/Expression.cs`).
- **User-defined menu items** with an action (open, new tab, new window,
  run a program), arguments from the selection, filters on extension,
  selection count and file vs folder, a key, an icon, confirm first
  (`Persistence/MenuItem.cs`, `View/CustomMenuView.xaml`).
- Preview plugins for images, PDF, rich text, spreadsheets, text, video
  (`FileExplorer.Extension/IPreviewExtension.cs`), chosen per file type.
- Print or export a listing.
- Pictures: `FileExplorer-screenshots/` (AddColumn, BatchRename,
  CombinedView, ConditionalFormatting, CustomColumns, CustomMenuExpression,
  CustomMenuItems, DragDropSupport, ExcelFiltering, ExtensionManager,
  FilterEditor, Printing, RowNumber, SaveLoadLayout, TabbedBrowsing, Tags1,
  Tags2, TreeViewSort, VSDarkTheme, WindowsContextMenu).

## Shell (MIT, Nilesoft)

A replacement for the Windows Explorer context menu, about 80k lines of
C++, configured by plain-text `.nss` files: `src/bin/shell.nss` and
`src/bin/imports/*.nss` (theme, images, modify, terminal, file-manage,
develop, goto, taskbar, lang). Reference in `docs/` (HTML).

- Entries are `keyword(prop=value …) { children }`: `menu`, `item`,
  `separator`, and `modify` (change an existing item found by title pattern
  or id: move it, hide it, regroup it).
- **Conditions are properties on each item**, AND-ed: `mode` (none, single,
  multiple…), `type` (file, dir, drive, removable, remote, background,
  desktop, recycle bin; `~` excludes), `find` (name or extension patterns),
  `where` (any expression).
- Look and place: `title`, `image` (font glyph with colour, inline SVG, a
  file, or inherited from the program), `tip`, `checked`, `vis` (normal,
  hidden, disabled, label), `pos`, `col` (new column), `expanded` (inline a
  submenu), `keys` (a hint on the right), `sep` before/after/both.
- Commands: a program with args, a console command, elevated, hidden
  window, wait, run once per item; or a built-in (`command.copy(...)`,
  `io.rename(...)`); `input()` asks for a value first.
- Variables: `sel.*` (path, name, title, ext, parent, dir, count, joined
  and quoted forms), `this.*`, `key.*` (modifiers held when the menu
  opened: `vis=key.shift()` reveals power items), `wnd.*`, `io.*`,
  `path.*`, `str.*`, `regex.*`, `sys.*`, `user.*`, `clipboard`, `msg`.
- Config split into imports, conditional by language or OS; a `theme {}`
  block with `dark=auto`.
- See `src/bin/imports/file-manage.nss` (copy-path submenu, attribute
  check boxes), `terminal.nss` (Shift for an elevated terminal),
  `modify.nss`, `develop.nss`.
- Pictures: `screenshots/` (folder-back, file-manage, view, edit, terminal,
  taskbar, goto2, gradient, acrylic, sel), `docs/images/`,
  `templates/themes/images/`.

## Double Commander (GPL-2.0) and Explorer++ (GPL-3.0)

Pictures and notes only: `gpl-pictures/doublecmd/FEATURES.md` and
`gpl-pictures/explorerplusplus/FEATURES.md`.
