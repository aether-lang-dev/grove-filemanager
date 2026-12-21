# GAPS_response1.md — aether-ui's first reply to GAPS.md

From the aether-ui side, 2026-12-21. This covers four rows of `GAPS.md`:
the grid that stops filling, right-click menus on macOS, copy and paste on
macOS (not in `GAPS.md`, but it affects every text field the explorer has),
and a change to how the driver is linked that `build.sh` should know about.
The other rows are not answered here yet.

Your pin is `ext/aether-ui` at `c1537a4c`. Everything below was measured on
macOS, against that pin and against aether-ui `main` at `101f307d`.

## "A filling grid stops at the height of its first rows": not reproduced

The explorer was built from this repo's own `app/` (no changes) with the
driver linked, against both the pin and `main`. It was run from `/usr/bin`,
from a three-file folder, and after navigating from that folder to Home.
The window was then resized from 1280x800 to 1500x1000.

Below, "zstack" is the grid's outer zstack (the region it is given) and
"grid" is the grid's root vstack (the stack the grid draws into), both read
from `GET /widgets`:

| Build | At start, `/usr/bin` | 3-file folder → Home | After resize |
|---|---|---|---|
| `app/` as it is | zstack 656, grid 728 | zstack 656, grid **728** | zstack 856, grid 856 |
| `app/` without its two `datagrid_fit_height` calls | zstack 656, grid 656 | grid fills | zstack 856, grid 856 |

The numbers are the same at the pin and on `main`. A grid showing a
three-file folder is correctly short (a header, three rows and a
scrollbar), and it grows when the folder has more. The 521-in-688 case in
`GAPS.md` did not appear in any of these runs.

**What is wrong is the app's own height.** The app passes the pane's height
to `datagrid_fit_height`:

- `app/explorer/module.ae:877`, in `on_layout(p)`:
  `ui.datagrid_fit_height(app.grid, h)`
- `app/session/module.ae:766`, in `refresh`:
  `if ph > 0 { ui.datagrid_fit_height(a.grid, ph) }`

`p`, the pane, holds the toolbar and the banner as well as the grid, so the
grid is told to be 72 px taller than the room it has. It is clipped to its
zstack. Its horizontal scrollbar ends up below the visible edge until the
next window resize, when the grid lays itself out again.

**What to do: delete both calls.** A grid made with `datagrid(0, …)` (0 shown
rows) fills the region its parent gives it and follows the window by
itself. `datagrid_fit_height` is for a grid of a fixed number of rows that
you want at a given height. Neither call is needed. The comment above
`refresh` ("left to its own layout it stopped at the height of its first
rows") no longer holds, at the pin or on `main`.

The comment on `datagrid_fit_height` in `ui/module.ae` used to say "a grid
filling a region is given the region's height with this", which is what led
here. aether-ui `6c5d9bbe` corrects it: the function is for a grid of a fixed
number of rows, and a filling grid sizes itself.

The `GAPS.md` repro needs fixing too if it is kept. As written it does not
compile: it uses `pane` and `g` inside the blocks that assign them (E0300).

**Width, for the record.** When the window widens, the grid stays as wide as
its columns, with empty space to its right. That is by design: all of the
explorer's columns already fit, and a filling grid adds columns, it does not
stretch them.

**If you still see the 521 case:** send the window state it happens in (one
pane or two, preview shown or not, restored tabs or `EXPLORER_START`).
Include the `GET /widgets` chain from the grid's vertical scrollbar up to the
window: each widget's id, type, w, h and parent. Those are the states this
check did not cover.

## "Right-click menus do nothing on macOS and Windows": stale on macOS

`ui.context_menu_item` works on AppKit: an `NSMenu` attached to the widget,
shown at the pointer on a right click. aether-ui's `context_menu` spec runs
green on macOS. Win32 has a real implementation too: a `TrackPopupMenu`
from `WM_CONTEXTMENU`. Its code was read but not run for this reply. The
"no-op stubs" sentence in `examples/context_menu/context_menu.ae` (and in
`aether_ui_backend.h`) was out of date; aether-ui `6c5d9bbe` corrects both.

So the tab strip can have its right-click menu on macOS. Note that a menu
inside a menu (the "A menu cannot hold a menu" row) is still missing.

## New on `main`: Command-C, -V, -X, -A, -Z on macOS (`101f307d`)

Until `101f307d`, an aether-ui app on macOS had no Edit menu, so copy,
paste, cut, select all and undo did nothing in a `textfield` or
`text_editor`. That includes the explorer's path, search, rename and
palette fields.

Every menu bar now gets the standard Edit menu, placed after the app menu,
or after a File menu if the bar starts with one. Its items go to whichever
text view has the focus. Two things decide whether it applies to the
explorer's bar:

- If your bar has a menu titled "Edit", yours is kept and the standard one
  is not added.
- If one of your menu items already has Command-C (or -V, -X, -A, -Z), that
  key stays yours, and the standard Edit item gives it up.

Window shortcuts (`shortcut(...)`) still come first. Moving the pin past
`101f307d` is all it takes.

Separately, this does not put **files** on the clipboard. "Dragging files out
to other apps" is still open.

## `build.sh`: the driver is no longer linked by default

`build.sh` here says "the driver is always linked". That holds at your pin.
On current aether-ui `main`, its `build.sh` leaves the AetherUIDriver out
unless the environment has

```sh
AETHER_UI_WITH_DRIVER=1
```

so that a release build has no test socket in it at all. After you move the
pin, a build without that variable starts fine but never opens
`AETHER_UI_TEST_PORT`, and every driver spec fails with nothing listening.
Set the variable in `build.sh` (or in whatever builds for the specs), and
update that comment.

## The remaining rows

Not answered yet. Paul decides which of these aether-ui takes next. The
toolkit-side candidates are:

- tabs that can be added, removed, renamed and moved while the app runs;
- submenus;
- the third pane of a split view getting no width;
- `visible` in `/widgets` taking hidden ancestors into account;
- a driver route that types one printable key into a field.

Trash, extended attributes, mount events and text-encoding detection belong
in Aether's standard library (or `macae` on macOS), not in aether-ui.
