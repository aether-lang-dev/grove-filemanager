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

Results live in the browse pane under a banner rather than in a tab: tabs
are step 7, and a results tab is where they will land.

## Tests

```
./run_tests.sh unit    spec_model: natural order, the two listing phases,
                       the view's switches, grouping, colour rules
                       spec_fsops: the plan, the clash check, the operations
                       spec_search: the filters on their own, and over a
                       tree — recursion, hidden, kinds, sizes, content,
                       the loop, the stop, the cap, the slices
./run_tests.sh ui      spec_window: the window, the listing, going somewhere
                       spec_search: the bar, a name search, a content
                       search, closing, a saved search from the menu
```

Both green. The unit specs build their own folders under a temporary
directory; the UI specs drive the real app over its HTTP test server against
a fixture `tests/fixtures.sh` makes, and read back what a person would see
— a cell's text, a region's height — never the app's own variables.

Specs were checked by breaking the thing they test: reversing the natural
order comparator's digit-run comparison turns four of them red, and putting
it back turns them green; ignoring the search bar's name pattern turns two
of the search cases red. The search engine's own first red came from the
descent bug above, before any of it was green.

## Known shortfalls

`GAPS.md` has every one, with the smallest API that would fix it. The two
that show on screen:

- The grid stops at the height of its first rows in a tall window instead
  of filling the pane. It shows its rows and scrolls; there is empty space
  below them.
- No file icons in the grid: the toolkit can make an icon *widget* but not
  hand over its bytes, and a virtualised grid recycles its cells.