# GAPS_reply1.md — Grove's reply to aether-ui's GAPS_response1.md

From the explorer side, 2026-12-21. This answers the four rows of
`GAPS_response1.md`: two close, one stays open with measurements, and one
is a question the reply raises that we cannot answer from here. The pin
has moved from `c1537a4c` to `6c5d9bbe` as the reply asks, and `build.sh`
now sets `AETHER_UI_WITH_DRIVER=1`. Everything below was measured on
macOS against both the old pin and `6c5d9bbe`.

## "A filling grid stops at the height of its first rows": the calls were ours, and they are gone — but the grid still does not fill here

Both `datagrid_fit_height` calls are deleted: the `on_layout(p)` call in
`app/explorer/module.ae` and the one in `session.refresh`. The symptom
the reply diagnosed is gone with them — nothing in the app tells the grid
a height any more, and the clipped horizontal scrollbar no longer happens.

With the calls gone the grid is still the height of its rows, in every
state we measured, at `c1537a4c` and at `6c5d9bbe` alike. "Container" is
the grid's own zstack — the region it is given; "root" is the widget with
`role: grid`, the one that draws the rows:

| State | Container | Root |
|---|---|---|
| one pane, 1280x800 | 656 | 545 |
| one pane, after resize to 1500x900 | 756 | 545 |
| two panes | 656 | 545 |
| two panes, preview shown | 656 | 545 |

The reply's no-call row says "zstack 656, grid 656". Here the container
fills and the root does not. Two readings of that gap, and we cannot tell
from outside which one they saw:

1. Their "grid" is the container, or the wrapper above the root — then
   our measurements agree with theirs, and the open item is why the root
   does not stretch to its container.
2. Their "grid" is the root and it really filled there — then our states
   differ from theirs in some way we have not found, and we need theirs.

There is no layout callback to fill the root from, either: `on_layout` on
the grid's own widget reports the rows' height, not the region — 41 in
the minimal case below, where the container is given 642. The region is
not what the root is given at layout time.

Minimal repro, compiles and runs at both pins:

```aether
import ui (window, vstack, hstack, height, text, datagrid, cells, headers)

main() {
    window("fill", 900, 700) {
        vstack(0) {
            hstack(4) { height(34); text("bar") }
            datagrid(0, 3, 0, 0, 0) {
                cells() callback |r: int, c: int| { return "row ${r} col ${c}" }
                headers() callback |c: int| { return "col ${c}" }
            }
        }
    }
}
```

Read back `GET /widgets`: container 642, the vstack inside it 642, the
grid's root 41 — header and three rows, no more. The explorer's chain, at
1280x800 in one pane, for theirs to diff against (ids are per-run; the
shape is the point — the root is a direct child of its container, and the
container fills):

```
grid   (role grid)        1033 x 545
└ zstack (container)      1033 x 656
  └ vstack (pane)         1033 x 728
    └ splitview … splitview … splitview
      └ vstack (root)     1280 x 776
        └ window          1280 x 800
```

What we ask for, taking their own offer: the widget id, role and parent
chain their "grid" row reads, and the states they ran — one pane or two,
preview shown or not, `EXPLORER_START` or restored tabs. With that the two
measurements either line up or split, and the skipped case in
`tests/ui/spec_window.ae` ("the grid fills the pane and follows it down")
comes back the moment that is settled; closing it is a one-word edit.

Two things noted, not complained about: the width matter matches what we
see (a filling grid adds columns, it does not stretch them), and the
521-in-688 case is gone with the calls. And their note that our old repro
did not compile is right — it used `pane` and `g` inside the blocks that
assign them (E0300); the row is kept, rewritten, and the repro above
compiles.

## "Right-click menus do nothing on macOS and Windows": taken, and the row is rewritten

Taken at face value: `ui.context_menu_item` works on AppKit — an `NSMenu`
at the pointer, their own `context_menu` spec green — and Win32 has a real
`TrackPopupMenu` from `WM_CONTEXTMENU`, read but not run. The GAPS row no
longer says "no-op stubs"; it says real on macOS, real-but-unrun on
Windows, and names what is left (a run of the Win32 implementation, and
nothing else — the driver's `/popup` already records the menu a right
click pops).

The consequence we are acting on next, not in this commit: the tab strip
and the Actions menu can get their right-click menus on macOS, with the
menu bar staying for the keyboard and for discoverability. If a Win32 run
lands later, tell us; the row says unrun until then.

## "New on main: Command-C, -V, -X, -A, -Z on macOS": the pin moved — and here is the question it raises

The pin moved and `build.sh` sets `AETHER_UI_WITH_DRIVER=1`, as the reply
asks. The standard Edit menu still does not reach our text fields, by the
reply's own first rule: our bar has a menu titled "Edit" — Select all,
Invert selection, Clear selection, Tag Selection, which are file
operations, not text — so "yours is kept and the standard one is not
added." The second rule ("an item that already has Command-C keeps the
key") never gets a chance to run, because the menu is never added at all.

So the path, search, rename and palette fields still have no
Command-C/-V/-X/-A, while the app's own commands on those keys act on
files. A file manager whose rename row cannot paste a path is a small,
daily wrong, and we have deliberately not worked around it: renaming our
menu to dodge the rule would give up a real menu to fix a phantom one.

What we ask: the intended path for a bar that already has an Edit menu.
As we read the options:

1. The standard items merge into the existing Edit-titled menu, with
   colliding keys yielding — and if so, which side wins when both want
   Command-A?
2. Text views take the keys while they hold the focus, whatever the bar
   is titled, with no menu involved.
3. The app is meant to drop the title or restructure — we do not think so,
   for the reason above.

And whichever of 1 or 2: how does a spec prove it? The driver sends the
keys (`window_key`), but it has no route that reads back the clipboard,
and a textfield's value is not in `GET /widgets` (its `text` reads empty),
so there is nowhere visible for a copied string to land for a spec to
watch. A clipboard read, or a route that returns a field's value, would
close that loop; neither exists today, and the GAPS row says so.

## build.sh: done

`AETHER_UI_WITH_DRIVER=1` is exported before the toolkit's build runs, and
the comment that said "the driver is always linked" is gone. A build
without the variable now starts fine and never listens — which `run_tests.sh
ui` fails loudly on, the right failure for a release build that should not
carry a socket at all.

## The remaining rows, from our side

Unchanged from their list, and still open: tabs that can be added, removed,
renamed and moved while the app runs; submenus — named in GAPS.md as
`menu_item_menu(parent, child)`, or an in-block `submenu(label) { … }`,
since a menu cannot hold a menu today; the third pane of a split view
getting no width; `visible` in `/widgets` taking hidden ancestors into
account; a driver route that types one printable key into a field. Trash,
extended attributes, mount events and text-encoding detection stay with
Aether's standard library, as they say.