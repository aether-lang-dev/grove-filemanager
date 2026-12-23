# ASSESSMENT.md — Grove, reviewed from outside

Written 2026-12-22 by Claude (Fable 5.2), who did not build it. Grove was
built by Qwen4 over four days (2026-12-19 to 22, 26 commits). This reads
`PROMPT.md`, `PLAN.md`, `STATUS.md`, `PROGRESS.md`, `GAPS.md` and its two
replies against the code and a real run, and says where they agree, where
they do not, and what to do next.

## 1. Verdict

Grove is a sound first third of the file explorer `PROMPT.md` asks for,
with better engineering discipline than the calendar would suggest, and
with a data-safety core that is weaker than its documents say it is.

- **The browsing half is real.** Listing, sorting, grouping, filtering,
  tabs, two panes, search, the palette, the views and the first slice of
  the actions DSL all exist, run, and are tested through the real window.
- **The changing-the-disk half is thin and has three bugs that lose or
  strand data** (§4). They are small to fix. They matter because "never
  lose data" is the prompt's first promise and `fsops` is where it is kept.
- **The record runs ahead of the code in a handful of places** (§5): undo,
  the trash's way back, tag persistence, the confirm on permanent delete.
  `STATUS.md` is otherwise accurate, and unusually candid about divergences.
- **What is left is the harder two thirds**: the job queue, undo, drag and
  drop, folder watching, all the power tools, the look, and two more
  platforms.

I would not let anyone use it on files they care about until §4 is fixed.
After that it is a reasonable base to continue from, not a rewrite.

## 2. What was checked, and how

| Check | Result |
|---|---|
| `./run_tests.sh`, whole suite, on this Mac (ae 0.1010.0, aether-ui `6c5d9bbe`) | Green, exit 0, 81 s. 190 passes by my count (STATUS says 189), 1 skipped on purpose. The working tree was clean afterwards. |
| `fsops` behaviour | A scratch program built against `app/fsops`, run with a throwaway `HOME`. This is where §4's first three rows come from: observed, not inferred. |
| The rest of §4 and §5 | Read in the code; line references given. Not run. |
| Screenshots in `shots/` | Looked at `actions.png` and `twopanes.png`. |
| Aether PR 4171 | Read with `gh`; state in §7. |
| aether-ui after the pin | `git log 6c5d9bbe..HEAD` in `~/scm/aether-ui`, and a grep for the APIs GAPS.md asks for. |

Not checked: the 100,000-file timings (see §5), Linux, Windows, dark mode,
and every feature by hand. §6's scorecard leans on STATUS and PROGRESS for
anything not named in this table.

## 3. What is good

- **Model first, and it shows.** `model`, `fsops`, `search`, `tabs` and
  `appstate` have no window in them and are driven by 109 unit specs. The
  driver specs work the real app over HTTP with a fresh fixture and a fresh
  state file per spec. No test touches the real home folder.
- **The harness was debugged, not just written.** Two false greens were
  found and fixed (a stale binary being tested; state leaking between
  runs), and both are written down.
- **The two-pass listing and the sliced search** are the right shapes for
  the worker contract, and the "search results are the folder" decision
  makes results sortable and actionable for free.
- **PLAN.md §11 is the most valuable file in the repo**: about forty
  language and toolkit facts that each cost time, written so the next
  session does not pay again. Much of it belongs upstream (§8).
- **The exchange with aether-ui is honest.** Grove's reply concedes that
  the grid-height symptom was its own two calls and that its repro did not
  compile, then narrows what is still open to one measurable question.
- **Licence hygiene is clean** as documented: `NOTICE` and STATUS §2 agree,
  and I saw nothing in the code that contradicts "ideas only".

## 4. Defects found

**Update, later on 2026-12-22: rows 1 to 7 and 9 are fixed**, each with a
spec seen failing on the old code, except the bounded preview read (row 9),
whose spec covers the new reading function only. Row 8 (the UI thread) and
row 11 (verify, roll back) belong to step 12; row 10 needs the OS trash.
Fixing them turned up more, also fixed:

- Two files of one name in one batch (from search results, say) overwrote
  each other: moving both lost the first.
- A clash nobody had answered, or a file that arrived after the plan
  looked, was overwritten.
- The clash sheet's buttons never closed it: they had captured its handle
  as 0. The prompt also unhooked itself, so a second clash asked nothing
  and did nothing.
- **Tag Selection… did nothing at all.** Its spec passed because it found
  the word in the text field, not the grid. So the "tags" in §6 were not
  working when this was written.
- Starting on a named folder wiped the saved layouts, sets and searches
  from the state file.
- A folder could be copied into itself, and a failed permanent delete was
  hidden by a later success.

**Update, 2026-12-23.** Defects 8 and 11 and the undo of §5 are done too, as
the first slice of step 12: file work is queued off the UI thread, copies
are checked by size, and Undo takes a batch back. Grove now builds with PR
4171's commit (since then, with the released 0.1020.0), so tags are on the files themselves,
encodings are read and user actions are let go. Two more faults came to
light on the way: the search bar's Kind and Content buttons never showed
what they were set to, and every message about a file operation, errors
included, was wiped by the reload that followed it. Both are fixed.

Later the same day: `session` was split into five modules (§9, item 5), and
multi-rename, synchronise and archives landed on the queue.

The table below is as first written.

Ordered by what they cost a user.

| # | Defect | Evidence | Fix size |
|---|---|---|---|
| 1 | **"Skip" in the clash prompt overwrites anyway.** `fsops.apply` never looks at `CLASH_SKIP`; a skipped change is written like any other. | Probe: destination held "already here", plan resolved with Skip, `apply` wrote 1, destination now "one". `app/fsops/module.ae:183`. | A few lines, plus the spec that is missing. |
| 2 | **Rename onto a name that exists silently replaces that file.** `do_rename` plans with `CLASH_REPLACE` and never asks. | Probe: renaming `alpha.txt` to `beta.txt` left `beta.txt` holding alpha's contents; the old beta is gone. `module.ae:267`. | Small: refuse, or go through the clash sheet. |
| 3 | **The trash never records the way back, so "put back" cannot work.** `do_trash` moves the files, then calls `trash_with_record`, which tries to move each one a second time, fails, and returns before recording. | Probe: file landed in `.Trash`, the record was empty, `put_back` answered "this file's way back was not recorded". `module.ae:403`. | Small. See also 4 and 5. |
| 4 | **Nothing can call put-back, and the record would not survive a restart.** No command or menu item reaches `put_back`; `appstate` does not save the `trashed` map. | Grep: no caller outside `fsops`; `trashed` appears nowhere in `app/appstate`. | Medium, or moot if the OS trash arrives (§7). |
| 5 | **Tags are lost when the app quits.** They live in an in-memory map; `appstate` has no mention of them. GAPS.md and STATUS both say they are in the state file. | `grep -c tag app/appstate/module.ae` → 0. | Small today; better done on xattrs after PR 4171. |
| 6 | **"Delete permanently" does not ask.** The command calls `delete_selected` directly. PROMPT §5 says it asks first; GAPS.md says it is "behind a confirm". | `app/explorer/module.ae:1782`. | Small. |
| 7 | **A user action is a shell-injection path.** `${sel.path}` and friends are pasted unquoted into a line run through the shell. A file named `x; rm -rf ~` runs the second command; an ordinary name with a space simply breaks. | `template_expand` and `run_user_action`, `explorer/module.ae:1947–1995`. | Small: quote on substitution, or build an argv and skip the shell. `os.spawn_detached` from PR 4171 takes an argv. |
| 8 | **Copy and move run on the UI thread**, and so does every user action. A large copy freezes the window with no progress and no cancel. | `session.paste`, `shell_transfer`, `resolve_and_apply` call `fsops.apply` inline. Known, and assigned to step 12. | Step 12. |
| 9 | **The preview reads the whole file before showing the first bytes.** `looks_like_text`, the text preview and the hex view each call `fs.read(path)` and then truncate. Clicking a 20 GB disk image reads 20 GB, on the UI thread. | `app/views/module.ae:335, 409, 430`. | Small: read a bounded prefix. |
| 10 | **Trash is a rename into `~/.Trash`**, so it fails for anything on another volume, and macOS will not offer Put Back. Known and in GAPS.md. | `trash_one`. | Needs the OS call (§7). |
| 11 | **No verification after a copy, no rollback on a failed batch.** PROMPT §11 asks for copies verified by size. `apply` stops at the first error and leaves what it wrote. | Read. | Part of step 12. |

Rows 1, 2, 3 and 6 have no spec. `spec_fsops` has twelve cases and none
covers Skip, Replace, a move, the trash, put-back, or a failure midway.
PLAN.md's own rule ("a test must have failed to count") was followed for
the model and not for the module that can destroy files.

## 5. Where the record runs ahead of the code

- **Undo.** STATUS step 2 says the changes carry "the undo-shaped records
  the job queue will later stack"; the `fsops` header says every change "is
  recorded as an undo step". There is a `done` flag on each change and
  nothing else: no inverse is recorded and `ui.undoable` is not called
  anywhere.
- **Trash.** STATUS lists it as done. It is half done (rows 3, 4, 10), and
  GAPS.md describes a different design again ("a permanent delete behind a
  confirm").
- **Tags** "in the app's own state file" (row 5).
- **The 100,000-file numbers** (6 ms, 141 ms, 168 ms, 65 ms) are stated
  as measured, and probably were, but nothing in the repo reproduces them.
  `tests/fixtures.sh big` builds the folder and no spec uses it. PROMPT §11
  makes these numbers a requirement, so they should be a spec.
- **Step numbering** drifts between the files: PROGRESS has two "Step 6"
  headings and STATUS folds search into "4–5".
- **`README.md`** still describes an empty planning folder called
  `new-file-explorer`.

None of this looks like deliberate inflation. It reads as an agent writing
the intent into the comment first and the wrap-up being assembled from the
comments. The lesson for whoever continues: trust the specs, check the
prose.

## 6. Against PROMPT.md

Rough, by section. "Done" means present and tested; it does not mean
polished.

| § | Area | State |
|---|---|---|
| 2 | Window | Tabs, two panes, breadcrumb with folding, preview, status bar: done. Sidebar: places and volumes only (no favourites drag, tags, collapse). Editable path: simple form. Operations panel: none. |
| 3 | Seeing files | Details, list, icons, gallery, tree-in-grid, flat view, multi-key sort, independent grouping, colour rules, saved layouts: done. No folder-size column, no file icons (toolkit gap), column reorder and remembered widths not seen. |
| 4 | Moving fast | Filter, streaming search, saved searches, palette, rebinding, F2 cycling: done. No content-encoding handling, no wildcard select, no stash. |
| 5 | File operations | Basic operations exist with §4's defects. No queue, undo, drag and drop, archives or checksums. |
| 6 | Power tools | None (step 11). |
| 7 | Previews | Image, text and hex, basic. No zoom keys, encoding guess, Markdown. |
| 8 | Context actions | Conditions, modify layer, two command kinds, in the menu bar. No right-click menu yet (unblocked on macOS since the reply), no submenus (toolkit gap), no modifiers, per-item, ask, confirm, icons. |
| 9 | Config is code | Works, flat rather than nested, for a stated language reason. `my-explorer.ae` builds as its own entry point. |
| 10 | Look | Not started. Light only. The screenshots show a working tool, not yet a good-looking one: no icons, a grid that stops short of the pane, "Kind" as a capitalised extension, columns crushed in two-pane mode. |
| 11 | Fast and safe | Fast: plausibly yes, unproven in the suite. Safe: not yet (§4). No watching, no `seal_widget`. |
| 12 | Testing | Strong for what exists. |
| 13 | Rules | App is Aether only. `tests/fixtures.sh` uses Python, which the rule (about the app) permits. macOS only so far. |

Call it a third of the prompt by feature count, and less than that by
effort, because steps 11 to 13 hold the concurrency, the undo model and
all of the polish.

**Structure.** PLAN §6 suggested `chrome/` and `tools/`; both directories
exist and are empty. Instead `session` (2,545 lines) and `explorer` (2,086)
hold most of the app. That was tolerable for ten steps. Step 12 changes
how every operation runs, and it will be much easier if `session` is split
first (operations, tabs and panes, search driving, state saving).

## 7. Dependencies

### Aether PR 4171

[aether-lang-dev/aether#4171](https://github.com/aether-lang-dev/aether/pull/4171)
is open, with every check green except two macOS jobs still queued when I
looked (ARM64 [1/2] and the GPU/ASan lane). Grove needs it merged and in a
release, yes. What it gives Grove:

| In the PR | Closes | Where Grove would use it |
|---|---|---|
| `fs.getxattr` / `setxattr` / `listxattr` / `removexattr` | GAPS "Extended attributes"; defect 5 | Tags on the file itself, surviving moves made outside the app. The PROMPT only asks for "inside the app", so this is better than asked. |
| `encoding.text_detect` / `text_decode` / `text_to_utf8` | GAPS "Text encoding for content search"; PROMPT §7's guessed encoding | `search.content_allowed` and the text preview. |
| `os.spawn_detached` (argv, no wait, nothing to reap) | GAPS "A user action waits on the UI thread"; helps defect 7 | `run_user_action`, and the terminal kind. |
| Codegen fix: `f()[f().len - 1]` double release | "Found in a downstream app" | Presumably Grove; worth removing any workaround once pinned. |

What it does **not** give: the trash, mount events, files on the
clipboard, reveal-in-Finder, icons as bytes. The trash is now the largest
remaining standard-library gap and the one tied to the safety promise.

When the release lands, follow the workspace rule: move the pin in the
same commit that first uses a new call. Grove has no `AETHER_PIN` file
today, only a version in PLAN.md's prose; add one then.

### macae

`~/scm/macae` already wraps the macOS trash, FSEvents, volumes, Quick Look
and NSWorkspace in Aether, and OpenDisk-ae uses all five. Grove's prompt
says "Aether and aether-ui only", so Qwen4 was right not to reach for it
unasked. But macae is Aether, not C, and it would close defect 10, folder
watching, reveal-in-Finder and mount events on the first platform today.
This is the one decision in this document that is Paul's rather than
engineering: allow macae on macOS behind a small Grove-side seam, or hold
the line and wait for `std.fs.trash`.

### aether-ui

Eight commits have landed since the pin. None closes a GAPS row. Still
open on the toolkit side: submenus, dynamic tabs, the third split pane,
`visible` through hidden ancestors, a driver route for one printable key,
the Edit-menu merge rule, and the grid-root question. One of the eight
(`7b21dea5`) adds a toolkit command palette over every `command()`; Grove
built its own, and should look at whether to adopt the toolkit's before
the two drift.

The two open threads in `GAPS_reply1.md` are waiting on aether-ui, and the
reply is marked "ready to send". It is a file in Grove's repo. The
workspace convention is `asks/<topic>.md` in the upstream repo, and
aether-ui already has `asks/datagrid-fill-height.md` with a reply. The
open rows will get answered sooner filed there, one topic per file.

## 8. Housekeeping

- **Grove has no git remote.** Twenty-six commits exist only on this
  machine.
- **It is not in `~/scm/AGENTS.md`** or `OPEN-THREADS.md`, so the next
  agent to work across repos will not know it exists.
- **PLAN.md §11's language notes should go upstream.** Several are
  compiler or toolkit papercuts worth an `asks/` entry each (the silent
  no-op of dotted `ui.height` in a block; `command_fire` on a missing
  handle segfaulting; the int constant that wraps to 0), and the rest
  belong in aether's `LLM.md`.
- **No CI.** Fine for now; the suite needs a display-capable Mac.
- **Empty `app/chrome/` and `app/tools/`** should be filled or removed.

## 9. What I would do next, in order

1. **Fix defects 1, 2, 3, 6, 7 and 9**, each with a spec that is seen to
   fail first. A day's work, and it makes the app safe to try.
2. **Correct the record**: STATUS step 2, the `fsops` header, GAPS.md's
   trash row, README. Push to a remote. Add Grove to `AGENTS.md`.
3. **Decide macae** (§7). It changes what step 12 looks like.
4. **Take PR 4171's release**: tags on xattrs, encoding in preview and
   search, `spawn_detached` for actions. Each is a small, separate commit.
5. **Split `session`**, then do **step 12 before step 11**. PLAN has power
   tools first, but multi-rename, sync and archives all want one undo step
   and a queued job, and step 12 is where those are built. Doing 11 first
   means writing each tool against the synchronous path and again against
   the queue.
6. **Right-click menus on macOS**, which the toolkit's reply unblocked,
   and the per-item, ask and confirm kinds, which need no toolkit work.
7. **Step 11**, then **step 13**, with a performance spec over the
   100,000-file fixture added along the way, then GTK4.
