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

## Tests

```
./run_tests.sh unit    spec_model: natural order, the two listing phases,
                       the view's switches, grouping, colour rules
./run_tests.sh ui      spec_window: the window, the listing, going somewhere
```

Both green. The unit specs build their own folders under a temporary
directory; the UI specs drive the real app over its HTTP test server against
a fixture `tests/fixtures.sh` makes, and read back what a person would see
— a cell's text, a region's height — never the app's own variables.

One spec was checked by breaking the thing it tests: reversing the natural
order comparator's digit-run comparison turns four of them red, and putting
it back turns them green.

## Known shortfalls

`GAPS.md` has every one, with the smallest API that would fix it. The two
that show on screen:

- The grid stops at the height of its first rows in a tall window instead
  of filling the pane. It shows its rows and scrolls; there is empty space
  below them.
- No file icons in the grid: the toolkit can make an icon *widget* but not
  hand over its bytes, and a virtualised grid recycles its cells.