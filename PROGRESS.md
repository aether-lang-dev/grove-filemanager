# PROGRESS.md — what works, with pictures

Each step ends with `./run_tests.sh` green, screenshots of the real window
looked at, and a commit. This file says what is true now.

Screenshots are of the real app, driven headless through its own test
server (`tools/shot.sh`), in the light appearance. The dark ones come with
the look-and-polish step.

## Step 1 — the skeleton, and one folder in one view

`build.sh`, `run.sh`, `run_tests.sh`, `tools/shot.sh`, `tests/fixtures.sh`.
A window through the DSL: a toolbar, a sidebar, the details grid, a status
bar. `EXPLORER_START` says where it opens.

![the first window](shots/filltest.png)

What is behind it, and why it is fast:

- **The model has no window in it.** `app/model` lists, sorts, groups,
  filters and formats; `tests/unit/spec_model.ae` drives it with no widget
  existing. Listing a folder of 102,000 files takes 6 ms for the names and
  141 ms more for their sizes; building the whole sorted view takes 168 ms.
- **The listing happens twice, on purpose.** The first delivery is the
  names in the order they came off the disk — rows on screen in about ten
  milliseconds. The second adds the sizes and the sorted order, a third of
  a second later. A slow network folder shows something immediately instead
  of showing nothing for a while.
- **The sort is one string per entry.** Writing the whole order — group,
  every sort key, folders first, the name — out once as a single string,
  and comparing those, took a 102,000-row sort from 877 ms to 121 ms. The
  comparator it replaced was a function call per comparison, and the call
  cost more than the work.
- **The grid is virtualised and made with zero visible rows and columns**,
  so it builds the twenty-odd cells on screen and no others. 100,000 rows
  cost the same to show as twenty.

What you can do: open a folder (double-click or Enter), go up, back and
forward, sort by clicking a header (Shift-click adds a key), group by kind,
date, size or extension, show and hide hidden files, filter by typing,
select with the mouse, and read a status line that counts the items, the
selection and the free space.

![the fixture folder](shots/crumb2.png)

The breadcrumb is a row of buttons, one per folder, each going somewhere;
a long path folds its middle into "…" which opens it. The colour rules from
the config are live: `.log` and `.tmp` rows are grey, and the emoji in
`café ☕.txt` sorts and renders.

## Step 2 — the changes to the disk

Copy, cut, paste, duplicate, new folder, rename, move to trash and delete
permanently, in the File and Edit menus and on their keys.

![a row picked](shots/selected.png)

The rule the whole of `app/fsops` is built around: **nothing is written
until the whole batch has been checked.** A copy of forty files whose third
destination is taken does not write the first two and then stop — it plans
all forty, finds the clash, and asks once. The prompt is one sheet for the
whole batch: Replace, Skip, Keep both, and "Keep both for the rest",
because a batch of forty should not be asked forty times. Keep both writes
to a free name beside the one asked for, counting up.

F2 opens a rename row above the grid with the name under the cursor in it;
F2 again moves the highlight from the name, to the extension, to the whole
name. Renaming in place is the edit a file manager makes most, so it does
not go through a dialog.

The trash is not the OS's trash. `std.fs` cannot put a file in the recycle
bin, so this moves it to `~/.Trash` under a free name and writes the way
back into the app's own state, which "put back" reads. `GAPS.md` has the
row and the call that would replace it.

Two bugs the specs found, both fixed, and both of the kind that pass a
casual look:

- A plan whose batch had not been asked yet decided `CLASH_NONE` for every
  clash, and `clash != CLASH_NONE` could not tell that from a change that
  never clashed — so `plan_resolve` returned the plan unchanged and the
  batch ran with no answer at all. `clashed` now says a destination was
  taken; `clash` says what to do about it.
- `format_size` divided an integer by 1024 and then looked for the fraction
  it had just thrown away: 37.9 KB came out as "0.0 KB".

## Step 3 — the preview

![the preview pane](shots/preview.png)

A third region beside the files, out of the way until Cmd+Shift+P asks
for it: a picture if the file is one, the text of a document with its
lines numbered, and the first bytes of anything else in hex. Beside it,
an information strip — what the file is, how big, when it changed, and
what it is tagged. For several files it says how many and what they weigh
together.

Two things about aether-ui's split view cost real time and are in
GAPS.md: it takes two panes well and a third badly (the third comes back
at zero width), and a widget made inside a plain function called from a
builder block comes back unattached. The preview is therefore a split
view inside a split view, built in the caller's own block.

## Steps 4–5 — planned before they are written (written up late)

The disk work — copy, move, duplicate, new folder, rename, trash, delete —
all goes through `app/fsops`: the whole batch is planned and every
destination looked at BEFORE anything is written, so a copy of forty files
whose third destination is taken does not write the first two and then
stop. A clash stops the batch and asks once, for the whole batch: one
sheet, four buttons — Replace, Skip, Keep both, Keep both for the rest —
and nothing is written until an answer comes. `spec_fsops` drives the plan,
the clash check and the operations with no window in sight.

## Step 6 — searching from here

Cmd+F, the toolbar's Search button, or the Search menu opens the search
bar: a name pattern, content to look for, and the folder to search from —
and behind "Details", which kinds, which sizes, which dates, and whether
the content is text or a regex. Results stream into the grid as they are
found, under a green banner that names the query and counts them, and they
sort, group, filter, select and act like any folder — because in every way
that matters they are one. Closing the results puts the folder back
exactly as it was.

![search results](shots/search.png)

How it works, and why it streams:

- **A search is a chain of background jobs, one slice each.** Each slice
  spends forty milliseconds walking whole directories on a pool thread and
  hands its state back through the worker's completion — the one shape the
  worker contract allows, a single ptr in and a single ptr out. The
  completion runs on the UI thread: it drains that slice's matches into
  the results folder, repaints the grid, and posts the next slice. Results
  arrive continuously instead of all at once at the end, and the window
  never waits on the disk.
- **Descent and reporting are separate things.** The kind mask decides
  what REPORTS, never what is walked through: "files only" still searches
  through folders, and a folder whose name does not match the pattern is
  still where the matches are. This was the bug the specs caught: folders
  that did not match were never entered, and thirteen cases went red.
- **Cancellation is cooperative, checked in two places** — between
  directories and every 256 entries — so Stop ends a scan of a million
  non-matches too, and a broken regex ends the search on the spot instead
  of failing the same way in every folder.
- **Symlinked folders are followed only when asked, and only once each:**
  the realpath of every target visited, so a `loop -> ..` ends instead of
  walking forever.
- **Filters run cheapest first.** Hidden, kind and name come from the
  directory listing alone; size and date after one stat per surviving
  candidate; content after a capped read of the file's first megabyte, a
  NUL in the first eight kilobytes meaning binary, skip. Text or regex —
  PCRE2, case-folding unless told otherwise — compiled once per search.
- **A search stops at ten thousand matches**, and the banner says so when
  the cap bites.

Measured, not asserted: the 102,000-file fixture folder — two thousand
`.log` matches among them — is searched in 65 ms.

What you can do: search by name (wildcards or substring, case folded), by
content (text or regex), by kind, by size range and by date range, from
any folder; sort, group, filter, select, copy and trash the results; stop
a search in flight; close the results and get your folder back; run the
saved searches the config declares (`saved_search` in `app/main.ae`, in
the Search menu).

Results live in the pane under a banner. They are per-tab state since
step 6 — a tab left behind keeps the results it had — but the banner is
still the banner, not a tab of its own.

## Step 6 — tabs

Browser-grade tabs: open, close, reopen, duplicate, rename, pin, lock and
freeze; drag to reorder; Cmd/Ctrl-click a folder for one behind the tab
you are looking at; named tab sets; and the tabs come back when the app
restarts.

![the strip](shots/tabs.png)

Four tabs and a pin. The one being looked at stands out, a pinned tab
keeps the front of the strip, and every tab that can be closed has a ×
beside it. The last tab has none, and neither has a locked or frozen one.

![the name row](shots/tabname.png)

The row a name is typed into, shared by "Rename Tab…" and "Save these
tabs as a Set…". One tab on the strip, and no × on it: the last one
cannot be closed.

What the shape is, and why it is small:

- **One folder is on the screen at a time, and a tab is that state put
  away.** `app/session` already held the listing, the selection and the
  sort keys in one struct that every view read; a tab is the same fields
  written into `app/tabs` and written back out again. Switching tabs is a
  put-away and a take-out, so the grid, the breadcrumb, the status line
  and the search bar follow the active tab without any of them knowing
  there is more than one. `app/tabs` is data and nothing else — no
  widget, no disk, no thread — which is why `tests/unit/spec_tabs.ae`
  drives the whole collection with no window existing.
- **The strip is `each`, not aether-ui's `tabs()`.** That widget is built
  at window-build time: `tab("…")` is a builder verb, and there is no add,
  remove, rename or reorder. A file explorer's tabs change while it runs,
  so the strip is a row of `each` re-rendered from the collection
  whenever the collection changes, and drag-to-reorder is the toolkit's
  `reorderable` over that row — which moves the row and lets the app
  rebuild, so a drag and a command are one path.
- **The two lock levels are two marks, not one.** A locked tab cannot be
  closed; a frozen one cannot be closed and its folder cannot change.
  Freezing does not set the other lock — `tabs_can_close` refuses a
  frozen tab on its own account — so unfreezing gives a tab back rather
  than leaving it locked by a mark nobody chose.
- **The listings are owned by the tabs, and the app borrows them.** That
  is what let `load` hand a folder back when it replaces one, and so stop
  a navigation from dropping a listing of a hundred thousand entries on
  the floor; the leak was there before and tabs made it worth fixing.
- **The tabs are written to the app's own state file** (`app/appstate`),
  under `$GROVE_STATE` or `~/.config/grove/state.json`, whenever a tab
  changes. An explicit `EXPLORER_START` wins over restoring, so a test, a
  screenshot and `./run.sh /some/folder` are not met with last week's
  tabs.

What you can do: Cmd+T for a new tab, Cmd+W to close the one being looked
at, Cmd+Shift+T to bring back the one closed last, Cmd+1…9 to go to one,
Ctrl+Tab and its shift to walk the strip, and the Tab menu for the rest —
duplicate, rename, pin, lock, freeze, close the others, and the sets.
Cmd-click a folder in the grid for a tab behind the one you are looking
at; Shift+Cmd-click for one in front; drag a tab along the strip to move
it. A folder already open in a tab goes to that tab rather than opening a
second one.

One thing a tab does not do yet: a search left behind is stopped, not
awaited. The results found so far stay on the tab and come back with it,
but the run does not resume behind your back.

And one thing the state file was missing, now there: the results banner
carries **Save search**, which names the search that is up through the same
row a tab is renamed through and writes it to the state file beside the
tabs, offered in the Search menu from then on. `GAPS.md` had it as the one
thing the file was missing; the button was the whole of it.

## Step 7 — two panes on demand

One key splits the window; each half is a whole app with its own tabs,
toolbar, breadcrumb and grid; the other half is the target — copy and move
go over with one key, the panes swap, the target can be made equal, and
the folder under the cursor can be sent across.

![two panes](shots/twopanes.png)

The left is on the fixture and the right is in Documents, each with its own
tab named for its own folder.

What the shape is:

- **A pane is a whole `session.App`.** The state that is one — the
  clipboard, the tags, the trash, the colour rules, the state file, the
  search bar, the name row, the status line — moved out of `App` into a
  `Shared` in the step before, and both panes point at the same one. The
  rest was already per-folder, so a second pane needed no new kind of
  thing, only a second one.
- **The window is written once.** `build_pane(app, shell)` builds a whole
  pane and is called twice from the window block. That rests on a probe,
  not an assumption: a container built in a plain function called from a
  builder block does attach — which the old notes said it did not, and
  which would have meant writing the window twice.
- **The second pane is built hidden and shown on the toggle**, because a
  hidden child of a split view takes no space. One pane and two are the
  same window with one thing shown or not.
- **The target operations reuse the plan-then-write rule** the clipboard
  uses: the whole batch is planned, every destination looked at, a clash
  stops the batch and asks once. Only the destination folder differs.
- **Clicking in a pane makes it the one the commands act on**, so the same
  key does the right thing in whichever half was touched.

What you can do: Cmd+backslash (or View ▸ Split Panes) to split and
un-split; F5 and F6 to copy or move the selection into the other pane;
Pane ▸ Swap Panes, Make Other Pane Equal, Send Cursor's Folder Across.

One thing it does not do yet: the named tab sets and the state file are
wired to the left pane's collection. A set saved while the right pane is
the one being looked at lands in the right pane's tabs and not in the menu,
which reads the left's. Moving the sets into `Shared` is the fix, and it
is noted in PLAN §11 for the step after next.

## Step 8 — the command palette

Cmd+Shift+P opens a bar above the panes; typing part of a command's name
narrows the list under it; Return or a click runs the one at the top.
Escape puts it back, and the folder behind it never moved.

![the palette](shots/palette.png)

"trash" narrows the whole app to one command, with its key beside it.

What the shape is:

- **Not modal.** A sheet would cover the folder being worked on and could
  not be clicked through; a row above the panes can be dismissed and the
  window behind stays where it was.
- **The list is the commands.** `declare_commands` already kept every
  action as an id, a label and an accel, so the palette lists, filters and
  fires those — a hidden command is hidden here too, and a match is a
  button as well as the thing Return runs.
- **The palette took Cmd+Shift+P and Preview moved off it** to
  Cmd+Option+P. A key can only mean one thing, and the palette is the more
  general of the two; a user's config rebinds either.
- **The list narrows on the field's own key, and on a slow tick.** A real
  keypress narrows it through `onkey`; the tick is for a text that arrived
  without one — a driver, a saved command — and it costs one read per tick
  while the palette is open and nothing when it is closed. The driver has
  no route that types a printable key into a field, so the tick is also
  what makes the palette testable (GAPS.md).

What you can do: Cmd+Shift+P (or Ctrl+Shift+P, or View ▸ Command Palette)
and type. Return runs the first match; a click runs the one clicked.

## Step 9, first half — the flat view

One toggle (Cmd+Shift+F, or View ▸ Flat View) shows every file in the
folder and all below it in one sortable list, ready to select by type and
act on. Toggling again puts the folder back.

- **The model gathers it.** `model.flatten_into` walks the tree and appends
  every entry into the one folder the views already read, so sorting,
  grouping, filtering, selecting and every file operation work on the flat
  list with no new machinery. Hidden files are gathered and left out by the
  view's switches, as everywhere else.
- **Depth is bounded** at twelve levels, so a symlink loop or a folder
  mounted under itself cannot walk forever.
- **A folder that cannot be listed does not lose the rest**: its files are
  simply absent and the error is reported.

**Tags as chips** also landed: Edit ▸ Tag Selection names the selection
through the same row a tab is renamed through, the Tags column shows each
tag as a small coloured cell (the colour from the tag's own bytes, so the
same tag is always the same colour), and a rename *inside* the app moves
the tag's key with the file — a tag survives being renamed, which is the
one place a path-keyed tag can be kept honest without xattrs (GAPS.md).

**Tree-in-grid** also landed: Cmd+Shift+O turns the details view into a
tree, folders carry a mark that says whether they are open, a double
click opens one in place (Enter and the breadcrumb still go somewhere),
and Cmd+Shift+] opens everything to the next depth, one to five, with
Cmd+Shift+[ collapsing. Each level is sorted the way the flat list is —
the same composite key, the same folders-first — because a tree that
sorted differently from the list it grew out of is a tree nobody can find
their way around. A row's entry is resolved through `entry_at`, which
knows a child row's index is into the folder listed for it and not into
the one on the screen; reading the folder directly was the one real bug
here, and the specs caught it.

**Per-folder saved layouts** also landed: View ▸ Save Layout for This
Folder (Cmd+Shift+S) keeps the sort, the grouping, the hidden switch and
the view mode against a folder in the app's state file, and a folder with
no layout of its own takes the nearest ancestor's — so a subfolder
inherits the folder above it without anyone saving it forty times. A
layout is applied when a folder is ARRIVED at, not on a reload of the one
already on the screen: a toggle inside a folder is a person changing that
folder's view, and a layout that reverted it the moment it was changed
would not be a layout, it would be a lock. The first version of this had
exactly that bug, and the spec caught it.

**List and icon views** also landed: View ▸ Details / List / Icon View
(Cmd+Shift+L and Cmd+Shift+I for the last two). The list hides every
column but the name; the icons puts a mark for the kind in front of the
name — 📁 🔗 🖼  🎵 🎬  — which is as close to an icon view as a
virtualised grid can get until the toolkit can hand over an icon's bytes
rather than a widget carrying one (GAPS.md). The columns are hidden and
shown on the one grid rather than three grids built and thrown away, so
the scroll survives the change and a hundred thousand rows cost the same
to show either way.

The first attempt at this shipped a spec that failed for a reason worth
writing down: the view-mode cases shared one running app with the specs
that toggle the tree, the flat view and the layouts, and by the time they
ran the app's state was whatever those had left behind. Their own file —
their own app — is what made them pass. The view also rides in a saved
layout's record, as its sixth field; the inheritance is `spec_layout`'s,
with no window in the way.

**The gallery** closes step 9: View ▸ Gallery (Cmd+Shift+K) shows the
folder's pictures as thumbnails, six to a row, at one of four sizes (96,
160, 256, 384 px) — "Gallery: next size" cycles them. The fixture's
pictures are real PNGs now, written by hand in `tests/fixtures.sh` (no
imaging library on a build box), one solid colour each, so there is
something genuine to thumbnail; before this, `Pictures/holiday.png` was a
zero-byte file and a gallery would have had nothing to show.

The gallery is not virtualised and caps at a hundred and twenty pictures,
which is the honest bound: a gallery of a hundred thousand pictures is not
a thing a person asks for, and stopping is better than a window that hangs.
A folder with no pictures says so rather than showing an empty pane.

That is all of step 9: the flat view, tags as chips, tree-in-grid,
per-folder saved layouts, the list and icon views, and the gallery.

## Step 10 — context actions, as a DSL

The first slice of PROMPT.md §8: the actions a person runs over a
selection, written in the config language, filtered by what is selected,
in a menu of its own.

- **Conditions are data on the command.** A command carries three: the
  selection's count (none, one, many), the kind every selected entry must
  be (file, folder, alias), and a wildcard every selected name must match
  (`*.md`). They AND; a command with none always holds. `action_when(id,
  count, kind, find)` sets them by the command's stable id — on one of the
  app's own or on the user's, alike.
- **The modify layer works on built-ins now.** `hide_action`,
  `rename_action`, `group_actions` and `action_when` record what they were
  told, and `apply_mods` runs the records after the built-ins exist. They
  used to scan the command list where they were called — which is before
  any built-in is in it, because the builder runs a config's block before
  its body — so hiding or renaming a built-in was a silent no-op. The
  header comment of `app/explorer` shipped that example for weeks; the
  spec that finally drove one through the menu is what caught it.
- **The user's own actions run.** `action(id, label, accel, kind, arg)`
  used to add a row to a list nothing read: no command handle, no key, no
  menu entry, nothing to fire. Now each one becomes a command of its own
  — the palette lists it, the keymap binds its key, the menus attach to
  it — and firing it fills its argument's `${sel.path}`, `${sel.name}`,
  `${sel.ext}` and `${sel.dir}` from the selection and runs it:
  `"terminal"` tells Terminal (AppleScript), `"program"` is a command
  line through the shell. It runs and waits on the UI thread, and says so
  in the status bar; the job queue is where it stops waiting (GAPS.md).
- **The Actions menu.** A menu bar menu between Edit and Tools: the
  user's own actions and any built-in given conditions, in the config's
  order, while their conditions hold — refilled whenever the selection
  moves (a flag each selection change sets, a 150 ms tick that reads it;
  select-all over a hundred thousand rows sets the flag a hundred
  thousand times and costs one rebuild). A menu with nothing in it says
  "No actions match the selection" in a disabled item rather than opening
  on nothing. The right-click that would open it natively is still a stub
  (GAPS.md), so for now it lives in the menu bar.
- **`my-explorer.ae`** at the repo root is the sample a user owns: the
  terminal under a one-thing rule, a TextEdit action under a
  one-`*.md`-file rule, Move to Trash under a many-files rule, and the
  modify layer commented beside them. `./build.sh my-explorer.ae` builds
  it; the build now stages the entry in its own directory first, because
  the toolkit's build links contrib libraries by what it finds importing
  them under the source's directory — and a source at the repo root has
  the whole tree under it, `ext/aether-ui`'s video_frame among them.

What §8 asks for that this slice does not: submenus, items revealed only
while a modifier is held, run-once-per-item, ask-first, confirm-first,
icons and check marks. They are the next pass over the same data, not a
second design. Submenus also wait on the toolkit — a menu cannot hold a
menu (GAPS.md) — so that pass starts with `menu_item_menu`.

**Tests.** `spec_actions` unit (15 cases: the three conditions and their
ANDs, the kind that no entry can be, what the menu lists, the modify
layer by id including the unknown id and the unknown words, and the
templates) and `spec_actions` UI (5 cases: the empty menu saying so, one
file bringing its three, the action running and the marker on the disk,
several files bringing the many-files rule and taking the one-file ones
away, a folder bringing the folder's own). Both were checked by breaking
the thing they test: `when_bit`'s "many" turned red one case, and the
kind condition turned off turned red exactly the two kind cases.

**Picture.** `shots/actions.png`, with one file selected — the state the
menu refills on. The menu itself is drawn by the OS and no window picture
carries it; what it holds in every state is the five driver cases.

## The toolkit's reply, and the pin move

aether-ui answered `GAPS.md` on 2026-12-21 — `GAPS_response1.md`, kept at
the repo root — and the pin moved from `c1537a4c` to `6c5d9bbe` to take
what the reply carries: the standard macOS Edit menu, the corrected
comments on `context_menu_item` and `datagrid_fit_height`, and the build
that leaves the driver out unless it is asked for it
(`AETHER_UI_WITH_DRIVER=1`, which `build.sh` now sets — a build without it
starts fine and never opens its test port).

Three things moved with it:

- **The grid's two `datagrid_fit_height` calls are gone.** They passed the
  pane's height — the toolbar's and the banner's included — so the grid was
  72 px taller than its room, clipped by its container, its horizontal
  scrollbar below the visible edge until the next window resize. The reply
  measured the app instead of the toolkit and found exactly that; the
  calls are deleted and the comment that justified them goes with them.
- **The filling grid still does not fill, here.** With the calls gone the
  grid is not clipped, but its root stays at its rows' height — 545 in a
  656 region, and 545 in a 756 region after a resize to 1500x900 — at the
  old pin and at main, in one pane, in two, and in two with the preview
  shown; `on_layout` on the grid's own widget reports the rows' height,
  not the region, so there is no layout callback to fill the root from.
  The reply's table says a filling grid fills by itself; that number has
  not reproduced here in any of those states, and the skipped case in
  `spec_window` stays skipped over the question, with both measurements
  written into GAPS.md and a repro that compiles. One consequence reached
  the specs: the fold hides the last rows' cells, so the two "everything
  visible" search cases now assert the folder's first entry, the banner
  and the hidden files staying out, rather than README.md at the fold —
  and no match count, because the search counts entries the view hides
  and a spec should not claim a count it cannot name.
- **The right-click row was stale, and the reply says so.**
  `context_menu_item` works on macOS — an `NSMenu` at the pointer, the
  toolkit's own spec green — and Win32 has a real implementation that was
  read but not run; the "no-op stubs" sentence was documentation, corrected
  in 6c5d9bbe. The tab strip can have its menu today; putting the
  selection's actions where a right-click expects them is the next pass,
  not a blocked one.

One question the move leaves open, asked of the toolkit rather than worked
around: the bar has a menu titled "Edit", so the standard Edit menu is not
added to it, and the path, search, rename and palette fields still have no
Command-C/-V/-X/-A — the app's own commands on those keys act on files,
not on text (GAPS.md).

After the move: 109 unit specs and 80 driver specs green, one of them
skipped over the grid question.

## Step 12, first slice — the queue, and undo

Every batch is a `fsops.Plan`, and a plan now runs in slices: `run_slice`
does about 60 ms of it on a pool thread, the completion on the UI thread
reads how far it got and posts the next. That is where a pause takes hold.
A finished plan has an `inverse`, which goes down the same road, so an
undo refuses to write over a newcomer exactly as a move does. What it made
is trashed rather than deleted; a file that was replaced cannot come back,
and undo says so.

Found by the specs or on re-reading: Put Back followed by Undo left a dead
step on top of the stack that blocked every one below it; the pause and
stop commands were registered but in no menu; and "Pause" never became
"Resume", because `ui.set_text` does not reach a button.

Tags moved onto the files, encodings are detected and user actions are
detached, all three with aether#4171.

## session split, and step 11's first three tools

`session` had grown to three thousand lines. It is now `state`, `listing`,
`tabbing`, `jobs` and `finding`, each built only on the ones before it, and
`session` passes their names on, so nothing that uses it changed.

The three tools share a shape: a module with no window in it that works out
what would happen (`renaming`, `syncing`, `packing`), a sheet that shows it
(`sheets`), and a plan for the queue.

- A rename puts names in an order that works: chains go last first, and in
  a ring one steps aside. A folder goes after what is in it.
- Synchronise never suggests a delete, moves what it would replace to the
  trash first so that undo is whole, and does not take a folder it cannot
  read for an empty one.
- An archive, or the folder it opens into, is made under another name and
  put in place when it is whole. Checked both ways against the system's
  `zip`, `unzip` and `tar`.

Copies now keep their tags, which `fs.copy` leaves behind.

## Step 11, two more — duplicates and checksums

Both rest on `hashing`, which reads a megabyte at a time and can be told to
stop, and both run in steps on a worker.

- `duplicates` narrows by size, then by the first 64 KB, and reads whole only
  what is still alike. Two names of one file are not duplicates, and the
  insides of packages are not looked in. Nothing is marked to begin with, the
  last of a set cannot be, and before anything goes to the trash both it and
  the one being kept are looked at again. On Aether's source tree (7,710
  files) it found the same 45 sets as a plain Python script, in half a second.
- `checksums` writes what `shasum -c` reads, odd names included, and reads
  that, BSD's `--tag` form, and a file holding one bare digest.

## Step 11, another — comparing two files, and whose a key is

`comparing` looks at the bytes first, so "identical" means identical, then
matches lines by Myers' algorithm in linear space; what is not text is shown
as hex. Two files with the same lines but other line ends, encoding or
spacing are said to differ in that. On 400 random pairs it changes as few
lines as an exhaustive search, and on 22 pairs of Grove's own files as few as
`diff -d`. Files with almost nothing in common are given up on as changed
throughout, and it says so.

Building it turned up a fault in every sheet: keys are heard by the whole
app, so Cmd+Backspace in a sheet's field, or in the filter, trashed what was
selected in the pane, and Cmd+V pasted files. A key now belongs to the sheet
while one is up, and to a field when it edits text.

## Step 11, two more — bookmarks and the stash

Both are a `keeping.Shelf`, an ordered list of paths that follows a file
Grove moves or renames; `shelving` is what the app does with them.

- The stash is shown as a search's results are, so every tool that works on
  files works on it. A folder and something inside it are never both in it.
  What is moved out of it leaves it, what is copied stays.
- Bookmarks are drawn by an `each`, so a drag reorders them as it does tabs.
- `place` and `favourite` in a config had never reached the sidebar. They do.
- The sidebar scrolls: 60 bookmarks had made the window 2,052 px tall.
- A save asked for by the right pane wrote that pane's tabs over the left's
  and lost every saved set of tabs. The left pane's are what is written now,
  with the sets of both.

## Step 11, another — looking into an archive

`inside` reads an archive's entries into an index, and the pane lists from
that as it would from the disk. A place in one has a path of its own,
`/home/me/box.zip/deep/one.txt`, so back, up, the breadcrumb, tabs, tree,
flat view and the clipboard work as they were.

- Copying out is an ordinary queued copy, with the clash prompt and undo. It
  unpacks only what was asked for. Every other change to such a path is
  refused in `fsops`, whoever asks; the commands also say so up front.
- An entry whose name climbs out, is absolute or has a backslash is left out
  and counted on the status line. A folder holding a link to outside the
  archive is not copied. Encrypted entries are listed and refused.
- 12,885 entries, 317 MB: a tar lists in about 0.15 s, its tar.gz in 0.7 s.
  What came out of tar, tar.gz and zip matched the original, by `diff -r`.
- Not here: writing into an archive, searching in one, an archive in an
  archive, opening a file straight from one, pictures in the gallery.
- A listing's worker wrote into whatever folder the pane had by the time it
  finished, and could use one that had been freed. It fills its own now.
- "Extract here" stopped at the library's 10,000 entries. A million now.

## Step 11, another — saved selections, and the right file

A saved selection is a name, a folder and paths (`keeping.Pick`), kept in
the state file. It follows files Grove moves or renames. One made in search
results has no folder of its own, and is found only where its files show.

Two faults came up on the way, and both could act on the wrong file:

- The selection was a flag per row, and sorting, filtering or opening a
  folder in the tree moved the rows under it. `rebuild` now notes it by path
  first and finds it again after; what is hidden is let go of. The cursor,
  the anchor and the name being typed in the rename row go by path too.
- In the tree, commands looked a nested row up in the top folder: trashing a
  file in an open folder trashed the folder. All of them use `entry_at` now.
  A folder selected along with things in it stands for them.

Also: a tab keeps its own open folders, they are listed again on a reload,
and rows in them show their sizes.

## Step 11, the last of it but one — dragging, and groups

`dropping` is the whole of a drag. The press asks the grid which row it is
on; past four points of movement what is selected is carried, and each move
asks the toolkit what shows under the pointer. Widgets that take a drop are
in one list, and a bookmark or a tab is looked up when it is dropped on, not
when it was drawn. The target is outlined, a folder's row is filled, and the
status line says what letting go would do. The files go by the same plans as
paste, so the clash question, the queue and undo are the same. The trash is
a trashing and not a move, or nothing could be put back.

It was played with real mouse events too, not only the driver's: a click
that slips by a point is still a click (that took a fix in aether-ui).

A bookmark group is a heading in the same list as the bookmarks, and what
follows it is in it. So the state file has the same shape, and dragging a
bookmark in or out is moving it along the list. A heading moves with its
group, between groups; removed, it lets its bookmarks go.

## Step 12, the rest — copying a piece at a time

`copying` replaces the system's copy of a tree. It looks at everything first,
which gives the total, then goes in pieces of 4 MB, so the queue can pause,
stop and say how far it is. Each file is written beside its place under
`.grove-part-…`, checked against the size and date it had at the start, and
renamed into place: a name never holds half a file, and a file that is being
replaced is there until the new one is whole. What is stopped or fails takes
back what it made and nothing else.

Two things were wrong before and are not now. A folder with a link to a
folder in it could not be copied at all, and a link to a file came out as a
file. And a folder could not be moved to another volume; now it is copied,
and then exactly what was copied is taken away, so a file that turned up in
it meanwhile stays.

A redo is the inverse of an undo, and there was nothing to write but the
second stack. Put Back goes through the queue, so it can be undone too.

The watch is `fs.watch_open`, looked at once a second from the window's own
thread. The new listing is made behind the one on the screen, and what was
picked stays picked. It waits for a job, a drag or a name being typed, and
for the folder to go quiet, but no longer than three seconds.

The specs move folders between two real volumes: `run_tests.sh` makes a disk
image, or uses `/dev/shm` on Linux.

## Columns, and what is in a folder

`columns` keeps which there are, their order and widths as one list for both
panes. The grid is made to look like the list, and a header dragged wider or
elsewhere is read back into it. The menu's marks are in the labels, since the
toolkit's items have none.

`sizing` adds folders up, off until it is asked for because it reads all
there is below. It starts when a listing has been up for a moment, goes a
slice at a time, and ends when the folder is left. Totals are kept, so
coming back shows the last one while it is counted again. It stays on one
volume, and says "+" when it could not read everything.

Permissions cost nothing: `fs.stat` takes as long as `fs.file_stat` did.

The unit specs were run on Linux too (CachyOS, 2026-12-23).

## The look, and the toolbar

`looks` has every colour, light and dark. Bars, buttons and words take theirs
from a style sheet by class; a grid's cells ask for a style each time, and
always say both their ground and their ink. The Look menu chooses as the
system, light or dark, and one of seven accents; both are remembered, and a
configuration can say them (`appearance("dark")`, `accent("#8e44c9")`).

The toolbar is one row for the window. Its buttons are commands by id, so
they grey out with the menus, and `toolbar_at` says which. Every explorer this
one learns from that there is a picture of has such a row. `glyphs` draws the
pictures with AeVG, one path each, so there are no files to ship and they are
coloured with everything else. Back, Forward, Up and Search moved there from
the pane's own bar, which keeps the path and the filter.

### Markdown (2026-12-23)

The toolkit's `ui.mdtext` reads it and `ui.markdown` draws it. Both were
written here and moved to aether-ui the same day, with the reader's tests.
They are not a port of anything. `views` adds the button to the source, the
colours, and what a link does.

- The toolkit has no label with two kinds of word in it. A block all of a kind
  is one label that wraps; any other has its lines broken by measuring words.
- It draws 120 rows, then more when asked. Adding to a long page has the
  toolkit work out all of it again: 43 KB at once held the window for a second.
- Looking for an end that is not there (a `*` with no other) is bounded by the
  document, so 64 KB of nothing but `*a ` is read promptly.
- The preview follows the selection however it was made, and not only a click
  in the grid. It and the sidebar can be made wider: both had been pinned.

Not there: footnotes, going to a heading further down the same page, colours
in code, and selecting the words (the source can be selected).

### Typing a path (2026-12-23)

`typed` works out what was meant and `pathbar` is the field. What is on the
disk under a name comes before what the name could be short for, so a folder
called "downloads" here is that folder. The names offered are read once per
folder, off the window's thread.

Found on the way: Escape in the command palette and in the name rows, and F2
pressed again in the rename row, had never worked. They were hung on a hook
that only a field of many lines has. One listener (`listen`, in `explorer`)
now hears the keys for all of them.

The sidebar reads down its left edge (asked for on 2026-12-23).

## Tests

```
./run_tests.sh unit    spec_model: natural order, the two listing phases,
                       the view's switches, grouping, colour rules
                       spec_fsops: the plan, the clash check, the operations
                       spec_search: the filters on their own, and over a
                       tree — recursion, hidden, kinds, sizes, content,
                       the loop, the stop, the cap, the slices
                       spec_tabs: the collection with no window in it —
                       opening, closing, the two locks, the pin, dragging,
                       naming, the sets
                       spec_layout: the record, the inheritance from the
                       nearest ancestor, the nearer one winning, and a
                       record that will not parse being ignored
                       spec_viewmodes: details, list and icons — its own
                       running app, because the view is state and a spec
                       that shares one is testing what came before
                       spec_gallery: the thumbnails at two sizes, the grid
                       coming back, and a folder with no pictures saying
                       so
                       spec_appstate: what goes into the state file comes
                       back out, and a file that will not parse is ignored
                       spec_actions: the three conditions and their ANDs,
                       what the menu lists, the modify layer by id, and
                       the templates — with no window in sight
./run_tests.sh ui      spec_window: the window, the listing, going somewhere
                       spec_search: the bar, a name search, a content
                       search, closing, a saved search from the menu
                       spec_tabs: the strip as a person sees it — opening,
                       switching, going by number, naming, the locks and
                       the pin, dragging, and the state file
                       spec_panes: the split, each pane's own tabs, one
                       pane moving and the other staying, and copying
                       over into the other
                       spec_palette: the bar opens, the list narrows, a
                       click runs the command, and nothing matches
                       spec_views: the flat view gathers what is below,
                       the toggle takes it away, the count follows, a tag
                       shows as a chip and survives a rename, and the tree
                       opens in place
                       spec_actions: the menu in every state a person can
                       put the selection in, and an action that runs
```

Both green: 125 unit specs and 89 driver specs, one skipped. The unit specs build their
own folders under a temporary directory; the UI specs drive the real app
over its HTTP test server against a fixture `tests/fixtures.sh` makes, and
read back what a person would see — a cell's text, a region's height —
never the app's own variables.

Specs were checked by breaking the thing they test: reversing the natural
order comparator's digit-run comparison turns four of them red, and putting
it back turns them green; ignoring the search bar's name pattern turns two
of the search cases red; dropping the frozen half of the second lock level
turns the freeze case red. The search engine's own first red came from the
descent bug above, before any of it was green.

Two of those reds were the app's, found by the specs rather than by
reading: the strip went on showing the folder a tab had left when the tab
was renamed, and the state file said which tab was active *before* the
switch rather than after it.

## A picture on its own, and the list by the keyboard (2026-12-23)

`viewer` shows one picture in a sheet, with the others in the folder either
side of it, in the order they are listed: Space, or a click on it in the
preview or the gallery. It zooms (5% to 1600%, about the pointer), pans,
turns by quarters, mirrors, and leaves the last one looked at selected.
`picturing` has the arithmetic and the pixels, and no window. A picture in an
archive is taken out to a temporary folder, read, and that is removed.

- Reading and decoding are off the window's thread, one at a time; stepping
  quickly shows the last one asked for.
- A side past 2,400 pixels is drawn from a halved copy until it is zoomed into.
  A 5000 by 3500 photo moves in about 15 ms a step and turns in under 80.

The arrows moved the grid's cursor and not Grove's selection, so Return opened
one file while F2, Space and the preview had another. `follow_key` ties them,
with Shift for a run, and Home and End for the first and last file. The list
has the keys back when a rename, a name row or the palette is put away, and
lets go of them while a sheet is up.

`spec_picturing` (10), `spec_picture` (8) and `spec_keys` (4).

## What text is read as, and several files at once (2026-12-23)

Over the text of a file in the preview is what it is read as. "Automatic"
says what the guess was. Anything else chosen is kept, in the state file, for
all that end the same: `.log`, or a whole name where there is no ending. A
file that did not look like text can be read as some, its NULs shown as ␀.
Only the preview goes by it; a search and a comparison still guess.

With several picked the preview counts files and folders, adds them up, says
when they were changed from and to, and lists the eight kinds that take most
room (`summing`, no window in it). A folder nobody has added up is said to be
left out.

`spec_summing` (3) and `spec_preview` (5).

## The keys on Linux (2026-12-23)

Back, forward, up, trash, delete, hidden files, tree depth and the picture
viewer had keys that did nothing on Linux, and Preview was on Super+P. GTK
could not read their names. `keynames` gives it ones it can, and Ctrl works
wherever Super does, as a desktop keeps many of the Super keys for itself.
The menus still show Cmd. Tried with keys sent through the X server.

`spec_keynames` (3).

## Disks that come and go, and copies that were cut off (2026-12-23)

The disks in the sidebar are asked for every three seconds, behind the window
(`drives`). A row is made or taken away only when a disk is, and how full each
is keeps up. On Linux what is under `/media`, `/run/media` and `/mnt` is there
too; it had only the root.

A copy is written as `.grove-part-…` until it is whole, and one that was killed
leaves that behind, where nobody sees it. A folder with some says so on the
status line, once they have not been written to for an hour; File, Clear
Unfinished Copies puts them in the trash, and undo has them back. Grove never
clears them by itself, as another window may be at one.

Two faults found on the way. A folder stopped being watched after the first
press of the mouse in its list. And opening a row that is no folder in the
tree kept a note of the selection that the next listing went back to.

`spec_drives` (3), `spec_disks` (3).

## The disk map (2026-12-23)

What fills a folder, as Disk Inventory X shows it: an outline, a cushioned
treemap and the kinds of file, side by side. The button is beside the
gallery's, and Cmd+Shift+M.

- `weighing` reads the folder and all below it, on a worker, into flat arrays;
  `tiling` lays it out and paints it; `diskmap` is the view.
- What is picked in one part is shown in the others and is the pane's
  selection, however far down: trash, rename, copy and the preview act on it.
- Going into a folder is going there: double click, Zoom In, the path, back
  and up, tabs. Nothing is read again until it goes above where it was read.
- A kind that is clicked is lit, and the rest go dark. The eight that take
  most have colours, which they keep; the others are grey.
- What Grove does is on the map at once: only the folders touched are read.
- On the map: arrows, Return and `-`. In the outline: Left and Right.

314,000 files, 68 GB: read in 4.5 s, painted in 10 ms.

Found on the way: the gallery had half the pane, and the list, hidden, the
other half; and it was filled by the count of the rows before.

The map's widgets are made when it is first shown. Made with the pane, its
two grids were in every window, and nineteen of the Mac's window suites could
no longer find the list's rows.

`spec_weighing` (4), `spec_tiling` (3), `spec_diskmap` (10).
Mac: 273 unit and 215 window tests; Linux: 273 and 213.

## The right click, and actions that ask (2026-12-23)

- A right click has a menu made as it opens: what can be done with what is
  selected, and nothing that cannot. On the empty part it is about the folder,
  on a tab about the tab, on the headers it is the columns; the gallery and the
  disk map have it too. Shift adds Delete permanently.
- `right_click_at` says what is in it; `action_held` puts an action behind a key.
- An action of a person's own can run once for each file (`action_each`), be
  given all of them (`${sel.paths}`), ask for a value (`action_ask`) and say
  what it is about to do (`action_confirm`). `my-explorer.ae` has one of each,
  and `spec_rightclick` drives it.
- Open, Open in New Tab, Copy Path and Show in Its Folder are commands.

Mended: an action ran on whatever was selected when it came by its key, the
palette or the Tools menu, whatever its conditions said; "Open in Terminal"
could only work on a Mac; Shift shortcuts and F2 work from a real keyboard on a
Mac (aether-ui); and `run_tests.sh` tested the old build when only the toolkit
had moved.

And one that mattered most: **the selection could move to another file** when
something else changed the open folder. The rows say which entry by number, the
new listing was taken before the selection was noted by path, and a number was
then another file's. What came next, Move to Trash too, was done to that one.
It had been so since folders began to follow the disk; `spec_selection` has it
now. Linux showed it, in a test that failed one time in a few.

288 unit specs and 232 driver specs.

## Windows (2026-12-23)

Built and tried on Windows 11 for the first time. It built as it was; what
assumed a Unix is now in one module, `app/pathname`: what a root is, a parent,
a name, where home is. Grove writes every path with "/", and one from outside
is turned round as it comes in.

- A person's own actions are run by PowerShell there, with its own quoting: a
  name is one word to it, whatever is in it. A template that uses a Unix
  command (`touch`, `chmod`) has to be written for the shell it is run by.
- The drives are in the sidebar; how full they are is not (`GAPS.md`).
- `build.sh` makes the program read text as UTF-8, or no file with an accent
  in its name could be opened.
- A link is never followed when folders are gone down into.
- The trash is Grove's own there too, `.Trash` in the home folder, and not the
  Recycle Bin.

Two faults it brought out were on every system. **The tree was not in order**:
its sort stopped at the first name already in its place. And a name with a
backslash in it lost what was before the backslash.

### Used from a keyboard, and seen by the window specs

Running the window specs there brought out what the unit specs could not:

- **No shortcut written with `Cmd` did anything** from a real keyboard. The
  driver sent them as Grove writes them, and so they passed. Grove listens for
  Windows' own words now, and `spec_keys` presses keys as a keyboard does.
- After something was given a name, the keys that edit text went on being the
  hidden field's: Ctrl+A and the trash key did nothing.
- F2 selected none of the name, so what was typed was added to it.
- The listing was a quarter as wide as it should be, and the disk map had no
  room. That was aether-ui's split view, mended there (`36438e9d`).

And on a Mac: "Open in Terminal" had been looking for a system called "macos",
which Aether calls "darwin", and so never found Terminal.

Closing the preview on a Mac left the list as narrow as it had been beside it;
aether-ui `0cf6a257` gives it the room back, with the sidebar where it was.

Not run on Windows, for want of anybody logged on: dropping files, right clicks, typing into a field with
real keys, and a very long Markdown page (Windows has room for about 1,800
widgets then, for all that runs, which is also why the window specs run one at
a time there). Nobody has yet looked at Grove on a Windows screen.

## File icons (2026-12-23)

Every name in a listing has an icon in front of it: a folder in the accent's
colour, a link, and thirteen others by extension, from text and code to
pictures, films, archives and programs. The icon view has the same ones large,
in taller rows, where it had an emoji. View ▸ File Icons takes them away from
the other views, and that is remembered; `file_icons_at(0)` in a configuration
starts without them.

- They are lines and shapes on a grid of 24 by 24 (`app/icons`), so there are
  no files to ship and one drawing does at every size.
- A cell of the grid holds words. The icons are one canvas floating over the
  start of the Name column (`app/iconstrip`), which moves with the column and
  lets the pointer through to the row. A name is still only the name, to a
  test and to a screen reader.
- It is drawn when the grid has asked for the last of its rows, and draws
  those. The first version worked the rows out from the height, and in the
  icon view showed an icon with no name below the last row.
- In the tree the icons stay in one line at the left, and the names go in.

Words are now in the middle of their rows, where on a Mac they were at the top.

README.md says what Grove is and how to build it. It was still the planning
folder's.

Unit and window specs: a Mac 303 and 242, Linux 303 and 240, Windows 299 and
215, all passing.

On Windows nobody has seen the icons on a screen. The specs find them drawn
and the pointer going through, and Windows says their canvas is above the rows.
A capture there does not show them: with nobody logged on, the toolkit draws a
capture widget by widget in the order they were made (GAPS.md).

## One way to write a key (2026-12-24)

aether-ui `796ba4b3` reads a key the same way everywhere, so Grove no longer
translates each into GTK's words and Windows'. `keynames` does one thing now:
off a Mac it writes Ctrl for Cmd and Alt for Option, as a key comes in.

- **The menus, the palette and the toolbar's tips say Ctrl on Linux and
  Windows.** They said Cmd.
- On Linux the Super key no longer does what Ctrl does. It did both.
- On Windows Alt with an arrow steps through a comparison. Not on Linux, where a
  sheet hears no shortcut.
- **A key in a configuration for a command that had none did nothing**, on
  every system. It works, and my-explorer has one.
- A command's key is written once, and not twice.

The driver's real keys go through the X server on Linux now, and brought out
that Ctrl+A, Ctrl+Shift+A, Space and Ctrl+↑ did nothing there while the list had
the focus, and never had. Mended in aether-ui (`59c7c9e4`). A spec with a window
up has an X screen of its own, as two on one took each other's keys.

## MD5 and SHA-1 (2026-12-24)

A list of MD5 or SHA-1 checksums said "not checked". It is checked now, by two
modules of aether-extra-cryptography, and the line at the bottom says that both
can be forged: a match means the file came whole, not that nobody changed it.
Grove does not offer to make them.

A checksum pasted into the Checksums window is compared with its own kind,
which its length tells. An MD5 pasted there used to match "none of these",
whatever the file was.

`spec_checksums` (8) and `spec_hashes` (5).

## A theme of one's own (2026-12-24)

Look ▸ Theme… changes the background, the text, the bars, what is behind the
tabs, the sidebar, the preview and the accent, for the light look and the dark
one apart. The window behind wears each change at once, and there are four to
start from: Grove, Paper, Harbour and High Contrast. It says when text would be
hard to read. As It Was takes it all back, and Copy makes the lines a
configuration would have (`colour_at("light", "bars", "#ebe1cc")`).

`looks` works the lesser tints out of the background and the text once either
is not Grove's own; until then every colour is what it was. Scroll bars and a
field's hint stay the system's (GAPS.md).

`spec_looks`, unit (6) and window (11).

The pin is now aether-ui `a19be76f`, for its changes to a cell's picture. Grove
does not use one yet (GAPS.md).

## Icons across the window, and tiles (2026-12-24)

The icon view was a row to each file with a larger icon. It goes across now, in
four sizes, and there are tiles: an icon with the kind and size beside it. Both
are a grid whose cells are the files (`app/wall`), so scrolling, the keys, the
pointer and dragging are the toolkit's; `app/flowing` says which file is in which
cell. A canvas over it draws the icons and names, two lines of each, shortened
before the ending. A group's heading has its line to itself. 100,000 files are
laid out in about a quarter of a second on this Mac.

Two older faults were found on the way:

- Grouping by date or by size stopped Grove, in any view: no room was made for
  the headings. The specs only grouped by kind.
- A saved layout wrote the view down and never read it back.

`spec_flowing` (3), `spec_wall` (11).

On Windows with nobody logged on two of `spec_wall`'s are left out, the right
click and the drag: the window is never shown, so no file is under a point. A
picture of it there has the wall as it should be.

## Known shortfalls

`GAPS.md` has every one, with the smallest API that would fix it. On screen:
the icons are Grove's own and not the system's, since the toolkit can make an
icon *widget* but not hand over its picture.

## Aether 0.1023.0 (2026-12-24)

`build.sh` asks for it now. 0.1021 to 0.1023 only add things, and Grove uses
none of them yet. All green with it: 310 unit and 260 window specs on a Mac, 568
in all on Linux, 306 and 229 on Windows. The Windows unit specs first failed on
every accented name, for want of the manifest's object (`GAPS.md`).

## The settings file has a copy behind it (2026-12-24)

A damaged `state.json` used to be ignored and then written over, tags,
bookmarks and all. Now each save keeps the good one it replaces as
`state.json.prev`; a damaged file is read from that, and the status line says
so. With no good one of either, the damaged file is moved to
`state.json.damaged` before the next is written. One from a newer Grove is
neither read nor written over. A file that is gone is a first run still.

It is not `std.recoverable`, which has the same shape: that takes 1 MiB at
most, which some ten thousand tagged or trashed files are past, and writes
nothing while both copies are damaged.

Specs: `spec_appstate` (4 more), `spec_recovery` (2).

## Thumbnails among the icons (2026-12-24)

In the icon view (but for the small ones) and in the tiles a picture is drawn
as itself. `app/thumbs` has them made: two at a time off the window's thread,
only for what the last drawings asked for, halved until they are near the size
they are wanted at, and kept up to 160 MB, the longest unseen going first. One
is known by path, size and time, so a picture that is saved again is made again.
What cannot be read keeps its icon, and so does a file of more than 64 MB and
anything in an archive. View > Thumbnails turns them off, and `thumbnails_at(0)`
in a configuration.

600 pictures of 1600 by 1200 scrolled through took 8.2 GB at first: aether-ui's
decoder let go of nothing on a Mac when it was not on the window's thread, which
the viewer has had too since it was written. With that mended, 620 MB.

Specs: `spec_thumbs` (5), `spec_wall` (4 more).

## Right clicks and drops tested on Windows (2026-12-24)

aether-ui `a1830384` answers what is under a point in a window that is not on a
screen, so `spec_rightclick`, `spec_dropping`, and what was left out of
`spec_wall` and `spec_compare`, run on Windows with nobody logged on. They pass.
Nobody has yet looked at Grove on a Windows screen.

## The folders beside one, and links (2026-12-24)

A right click on a segment of the path has the folders beside that one, the one
you are in marked, and goes to the one chosen. They are read off the window's
thread, in natural order, without the hidden ones unless those are shown, and
of more than forty the forty nearest, with a line saying how many more there
are. The top of a disk has none, and neither has a folder in an archive.

File > Make Link puts a symbolic link beside each thing selected, "Link to
notes.txt", and Make Hard Link another name for the same file. Both can be
undone, which takes the link away and leaves what it is to. A link that cannot
be made says so and is not swapped for the other kind, as the code did that had
been there unused; on Windows a symbolic one wants Developer Mode.

Specs: `spec_model` (1 more), `spec_fsops` (2), `spec_rightclick` (2).

The pin is now aether-ui `a922003e`, whose decoder gives its memory back.

## How the filter matches (2026-12-24)

An accent no longer hides a name: "cafe" finds "café", however the disk spells
it, for the letters of the Latin alphabets in Europe. That, matching at the
start and at the end, and capitals were switches in the code that nothing read
or nothing could turn; each has a command now (View, and the palette), as has
letters apart or together, and the status line says what it was turned to. They
are the tab's, and a new start has them as they come. A `*` or a `?` makes a
pattern of the whole name whichever way the filter is set; it had been looked
for as a letter.

The pin is aether-ui `71533adf`: what is held on the real keyboard is no longer
part of a click the driver makes, which had a Mac's specs fail when somebody
was typing.

Specs: `spec_model` (3 more), `spec_views` (3).

## How far back (2026-12-24)

A right click on Back or Forward in the toolbar has the last twenty places that
way, the nearest first, and goes straight to the one chosen; the ones passed
over are still there the other way. Two folders of the same name are told apart
by what they are in.

A tab opened on a folder, or brought back when Grove starts, had not kept that
folder as somewhere it had been, so Back stopped one short of it. It does now,
and a tab's name follows Back and Forward as it does any other way of going.

Specs: `spec_rightclick` (1 more).

## Selecting by kind and by name (2026-12-24)

Selection > Select the Same Kind adds everything here of the kinds that are
selected. Select by Name… and Deselect by Name… ask for a pattern, or part of a
name, and add to the selection or take from it, whatever the case. The matching
had been written long since and had no command.

Specs: `spec_selection` (3 more).

## Right clicks on Linux do something (2026-12-24)

Until aether-ui `aa7a11ee` a real click or Return on an item of a right click's
menu did nothing on Linux: the specs choose through the driver, which goes
round the menu. With the pin at `94a0ad0a` it was tried on an X server of its
own with a mouse and keyboard that X takes for real: Return in a row's menu and
a click in a path segment's both do what they say. A row's menu still opens in
the wrong place there (`GAPS.md`).

## A window without its sidebar (2026-12-24)

View > Sidebar (Cmd+Option+S) puts it away and brings it back as wide as it was.
Which it is comes back when Grove starts.

Specs: `spec_viewmodes` (2 more).

## New File, Copy To and Move To, and a path's other forms (2026-12-24)

File > New File makes an empty one. Copy To… and Move To… ask for a folder with
the system's own dialog, begin where the last one was, and go the way of any
copy: checked first, queued, undone in one step. Beside Copy Path are Copy Name,
Copy Path, Quoted (as a shell wants it, or Windows) and Copy file:// Address. The
preview says who may read, write and run a file.

Replace, when it is the same file that would be replaced, or the folder the thing
is in, is refused and says why. Before, the first said it had worked and the
second gave the system's error; neither lost anything.

Specs: `spec_pathname` (1 more), `spec_fsops` (1 more), `spec_tools` (4).

## Grouping by tag (2026-12-24)

View > Group by tag. A file with several is under its first, and those with none
come last.

Specs: `spec_model` (1 more), `spec_safety` (1 more).

## Changing a key while Grove runs (2026-12-24)

Tools > Change a Key… asks in the command palette whose key, and then for the key
itself, pressed. "No key" and "The key it came with" are beside it, and Escape
leaves it. A key that another command had is taken from it, and the message says
which. The menus, the palette and the tooltips say the new one at once, and it is
there the next time. Put All Keys Back undoes every change.

A key needs Cmd, Ctrl or Option with it, or to be F1 to F24: a plain letter would
get in the way of typing to filter.

It is not in a sheet since on Linux a sheet hears no keys (`GAPS.md`). Who has
which key is worked out in `app/keying`, which knows nothing of the window. Tried
on Linux with a real keyboard too: Ctrl+A is heard and not taken by a field, and a
command does not run while its key is being given away.

Specs: `spec_keying` (7), `spec_rebinding` (4).

## What is selected stays when the folder is read again (2026-12-24)

A job that ended in the folder on the screen, and Reload, took away whatever was
selected: a new listing meant a new selection, even of the same folder. Now it is
found again by path, as is the cursor. Going to another folder and back still
starts with nothing selected.

Specs: `spec_selection` (3 more).

## Numbered queues (2026-12-24)

There are three. Everything asked for goes into the first, where one job runs at
a time, so nothing fights over a disk unasked. A job that is waiting has a "To
queue 2" button, for whoever knows that it is for another disk; it then runs
beside the first, with a line of its own to pause or stop it. The menu's Pause
and Stop are for all of them.

- **Two at once have no file in common.** `fsops.touch_of` writes down what a
  plan reads and writes, and `touches_meet` says whether one must wait: when
  either writes, moves or trashes what the other uses, or a folder above or below
  it. In small letters, as many a disk takes "A" for "a". A job kept back by that
  says so.
- **A plan is a worker's while it runs**, so what it touches is written down
  between two slices, when another job first wants to know.
- **Undo and Redo are still refused while anything runs.**
- **What is being written has a name that differs by queue.** It was the time in
  milliseconds, looked for and then opened: two queues writing in one folder
  could have come to the same one.

Specs: `spec_fsops` and `spec_queue` (one and two more), `spec_copying`.

## The pins moved: Aether 0.1025.0, aether-ui 6ab7fbe0 (2026-12-24)

- **On Linux a right click's menu opens at the pointer**, and **a sheet hears
  keys**: Alt with an arrow steps through a comparison. Both tried on an X server
  with a real mouse and a real keyboard; `spec_compare` presses real keys there now.
- **On Windows setting a field's text tells its state**, so Grove no longer does it
  beside every `set_text`.
- **Aether 0.1025.0** tells GCC 15 and 16 not to pass one caller's constant to
  another's call. The Linux machine Grove is tested on has GCC 16.

GAPS.md has lost what that mended.

## Opened again by somebody who has used it (2026-12-24)

Pictures for the README showed what no spec had looked at: every spec starts with
no settings, and a person does so once.

- **With a look that was chosen before, the toolbar's words were over its
  pictures.** The look came back after the toolbar was made. It is drawn again now.
- **The last two headers stayed light in the dark.** A grid makes them once the
  window has its size; Grove hears of each new one and colours it.
- **A path in the home folder begins with Home**, not with the root and what is
  between.
- **Disks go by their names**, and a Mac's own (Recovery, what an update leaves
  mounted, the data half of a system disk) are left out, as in Finder.
- **A tab brought back after a restart kept its old folder's name** wherever it went.
  Only one a person named does now.
- **The second pane's + was a sliver.** It was measured while the pane was hidden.
- **The compare sheet showed a Mac's key signs everywhere**, and its line numbers
  touched the text.

Specs: `spec_home`, which starts at home with a dark look kept, and `spec_drives`
(two more).

## A set of tabs as one bookmark (2026-12-24)

Go, Bookmark These Tabs… keeps the folders of this pane's tabs, and the names a
person gave them, as one bookmark, and asks what to call it. A click opens them
beside the tabs that are there, so nothing is lost by it (a set in the Tab menu
takes their place, as before); a folder that is open already is not opened twice,
and one that is not there now is said and skipped. They follow a folder that is
renamed or moved. Bookmarks were already put in order by dragging.

## Icons in the rows, and a dark that is dark all over (2026-12-24)

With aether-ui `4ef6c2d8`:

- **The file icons are in the cells.** They were on a canvas floating over the
  Name column, drawn again whenever the grid was; `iconstrip` is gone. A cell takes
  a picture's bytes, so `raster` draws the same lines into pixels and `icons` makes
  a PNG of them, once for each kind. It is all Aether, needs no window, and is clear
  round the icon on every system.
- **Dark and Light are the whole window's.** Buttons, scroll bars, fields and their
  hints go with the look that was picked; on a light desktop they used to stay
  light, and the buttons Grove coloured itself lost their padding on a Mac.
- Gone with that: our own button colours, colouring the headers again, putting a
  toolbar picture back after a change of look, and centring every cell by hand.

Specs: `spec_raster`, and `spec_icons` in both places.

aether-ui `a9e3fc0b` the same evening: **a short list fills its pane**, with the
scroll bar at the foot of it. The case in `spec_window` that had been skipped since
the start is on, and passes.

## Tags in the sidebar, and off again (2026-12-24)

- **The tags in use are in the sidebar**, each with a dot of its chip's colour. A
  click shows every file that has it, from any folder, as the stash is shown, so
  everything that works on files works there; another click puts the folder back.
  Files dropped on a tag get it.
- **A tag comes off**: Take a Tag Off… in the Edit menu, and in a right click on
  something that has one, with the likely tag filled in. Until now one could only be
  put on. Several can be typed at once, "work, red".
- A tag is on the file, so nobody has a list of them. Grove keeps one of the files it
  tagged or has seen tagged in a listing, follows them through a rename, a move and
  the trash, and asks the disk again before showing them. One that has gone is
  forgotten, unless its folder has gone too, which may be a disk that is unplugged.
- **Each disk has a bar** of how full it is. One that will not say has none (on
  Windows that was all of them, until Aether 0.1027.0).

Undo and redo take a batch of tags back and put it on again, as one step.

Specs: `spec_tagging`, and the parts without a window in `spec_model`, `spec_drives`
and `spec_appstate`.

## Aether 0.1027.0 (2026-12-24)

Its [#4205](https://github.com/aether-lang-dev/aether/pull/4205) has most of what
Grove had asked for.

- **The settings file is kept by `std.recoverable`**, with a limit of 64 MB and a
  damaged one set aside. Grove's own code for the same is gone. Taken away, it is
  still a first run, though the copy before it is there.
- Found on the way, and older: **a file whose name is not UTF-8 spoiled the whole
  settings file**, if it was tagged or its folder open in a tab. Now only that name
  is lost from it.
- **The disk map weighs a big file by the room it takes** when that is less than its
  length: one with holes, one the disk has compressed, one that is only in the cloud.
- **Windows**: how full a disk is; PowerShell started without `conhost`; the manifest
  taken from the release and not made here.

## Menus in menus, and the rest of the mouse (2026-12-24)

aether-ui `a5f3d767` has what these waited for.

- **Menus inside menus**: Icon Size, Group By, The Filter and Layout in the View menu,
  Copy as Text in File. A right click has Copy as Text and Compress. A configuration
  can make its own, in the Actions menu and the right click: `action_under("tools.link",
  "Keep")`.
- **What is on has a check mark**: the view, the grouping, the filter's switches, the
  sidebar, a tab that is pinned, all for the pane that is being looked at.
- **A middle click** opens a folder in a tab behind: in a listing, the sidebar and the
  path. On a tab it closes it. **Back and Forward on the mouse** go where the tab has
  been.
- **Files copied here can be pasted in another program**, and what was copied there
  can be pasted here. What was copied last is what is pasted, wherever that was.
- **Show in Finder**, or Explorer, or the Linux file manager.
- **Closing while files are being written asks first**: Go On, or Stop and Close.
- **Shift+F10 opens the right click's menu** beside the row the cursor is on.
- Icons are sharp on Linux, and quicker to scroll on Windows: 128 ms a screenful
  there, from 205.

Specs: `spec_menus` and `spec_apps`. Headless, the clipboard is the driver's own and
what would be shown in the file manager is only written down, so neither has been
tried with a real Finder or Explorer.

## One small language, for conditions, new names and columns (2026-12-24)

`app/formula`: sums, text, comparisons and two dozen functions, about a file's name,
size, date, kind and tags. It is read once and says plainly what is wrong with it.

- **Columns of your own**, from the Columns menu: a title, and what it says, such as
  `if(size > 10 MB, "big", "")`. It is tried on the selected file as it is typed. They
  sort, move, hide and are remembered as the others are; there is room for four. (A
  folder of 100,000 files is sorted by one in under half a second.) A
  configuration can make them too: `own_column("Days Old", "age")`.
- **Rename many** takes one in the pattern: `{= pad(n, 3) & "-" & upper(stem) }{ext}`.
- **A menu item's condition**: `action_if("tools.shrink", "ext = \"mp4\" and size > 100 MB")`
  has to be so of every file that is selected.

`run_tests.sh` now builds again whenever what is in the files has changed. It went by
their dates, and on Windows, where the tree is copied from a Mac, that tested an old
`my-explorer`.

Specs: `spec_formula`, `spec_reckoning`, and more in `spec_renaming`, `spec_columns` and
`spec_actions`.

## aether-ui 49ea31a7 (2026-12-24)

- **A file dropped from another app goes where it is let go**: on a bookmark, a place, a
  tab, a part of the path, a folder's row, the stash or a tag. Anywhere else it goes in
  the pane in use, as before. It is always a copy.
- A row in the sidebar is one button, with its words at the left.
- The disk map is painted with as many pixels as the screen has, which is a quarter of
  the work where a point is one pixel.
- `build.sh` no longer passes the Windows manifest: aether-ui links it.

## Which pane is in use (2026-12-24)

- With two panes, **the one in use has a line of the accent colour over it**. Nothing
  said which it was, and copy, paste, a new tab and the rest go by it.
- **Go to Other Pane** (Cmd+Shift+\, in the Pane menu) goes to the other one, and the
  arrow keys, the status line and the preview go with it.

## Get Info, and a name by typing it (2026-12-24)

- **Get Info…** (Cmd+I, in the File menu and the right click): what a file is, where,
  its size to the byte, when it was changed, where a link leads, how many names it has.
  A folder's size is added up while the sheet is open. Of several files it says what
  they come to.
- **Permissions can be changed** there: read, change and run, for the owner, the group
  and everyone else. One that only some of the files have is left as it is on each
  unless it is pressed. It is a job like the others, and undo puts each file's own back.
  A link is left alone. Not on Windows, which keeps permissions another way.
- **Letters typed at the list go to the name they begin**; the same letter again goes to
  the next one.
- **Dates were Greenwich's, not the clocks' here.** "today 14:02" was an hour out in a
  British summer, and "yesterday" began at the wrong midnight. Now they are local, the
  groups Today and Yesterday go by midnight and not by 24 hours, and This year is this
  year. `spec_dates` runs with Tokyo's clocks.

Specs: `spec_info`, `spec_particulars`, `spec_leaping`, `spec_dates`, and one more in
`spec_keys`.

## Files to and from other programs (2026-12-25)

On aether-ui `f37794e4`.

- **Files are dragged out of the window**, to any program that takes them: all that is
  selected, when one of them is dragged. At the window's edge the drag becomes the
  system's. Brought back within a minute it is let go as if it had never left: moved, or
  copied with Option held. What is in an archive stays, being no file yet.
- **A cut goes both ways.** What is cut here is cut for Explorer, Files or Dolphin, and
  what they cut is moved here, once. Finder has no cut, and pastes a copy.
- **Open With…** (File menu and right click): the programs of the machine, by typing part
  of a name, with the one last used for that kind of file first and chosen. A name that is
  in no list is tried as a program. They are found in a Mac's application folders, in
  Linux's `.desktop` files that take a file, and in Windows' Start menu.
- An action in the configuration can be of the kind `"app"`: `action("tools.edit", "Edit",
  "", "app", "TextEdit")` opens each file that is selected.

Specs: `spec_opening`, and more in `spec_menus`, `spec_apps` and `spec_dropping`. The driver
only writes a drag down, so `tests/real_drag.sh` does one with a real pointer, on Linux:
one file and then two onto another program's window, and one out and back onto a folder.

Small files are copied in about four fifths of the time on Windows: its own copy brings the
permissions and the attributes along, and Grove set them again. Most of what is left is
that copy, at 4 ms a file, and the rename that puts it in its place.
