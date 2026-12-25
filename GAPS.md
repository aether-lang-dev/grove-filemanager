# GAPS.md — what Aether and aether-ui still lack

What Grove needs and cannot have yet, the smallest thing that would mend it, and
what Grove does meanwhile. None of it is worked round with C. What has been mended
is taken out; `git log GAPS.md` has it.

Looked at again on 2026-12-25, against aether-ui `f37794e4` and Aether 0.1029.0.

## Aether

### Files

- **The trash.** Nothing in `std.fs` puts a file in it or takes it out. Grove moves
  it there itself and remembers where from. So Finder's own Put Back does not know,
  and a file on another volume is copied to the home disk to go. Wanted: `fs.trash(path)` and
  `fs.trash_restore(id)`. There is a design in the pull request,
  `docs/design/fs-trash.md`.
- **A file's date cannot be set.** A copy, and what comes out of a tar that is being
  browsed, is dated now. Synchronise therefore reads two files of one size when their
  dates differ. Wanted: `fs.set_mtime(path, seconds)`, and `fs.copy` able to keep it.
- **No date of making in `fs.Stat`**, so there can be no Created column.
- **`fs.copy_tree` stumbles on links**: one to a file is copied as the file, and one
  to a folder stops the copy. Attributes stay behind. Grove has its own (`copying`).
- **`fs.mount_options` leaves out `nobrowse`**, which is how a Mac marks the volumes
  Finder does not show. Grove goes by their names.
- **Nothing says a drive came or went.** Grove goes on asking `fs.mounts()`.
- **`fs.watch_open` watches one folder**, so the disk map hears nothing of what others
  do further down until Reload.

### Archives

- **Zip keeps no permissions, dates or links**, and gives no entry's date. Grove will
  not zip a folder with a link in it and says to use a tar.gz; the date column is
  blank. Wanted: the mode and date on `writer_add`, `zip.entry_mtime(ar, i)`, and
  `preserve_mode` and `preserve_mtime` on `extract`, as `std.tar` has.
- **gzip only in one piece in memory, with no bound.** `packing` inflates it twice, to
  see that it is under a gigabyte. A file in several parts is refused. Wanted: a
  streaming inflate, or `gzip_inflate_max(data, max)`.

### The language

- **A name passed on can be taken for another module's.** With an `undo` that `session`
  had imported and exported, `session.undo(a)` was compiled as `ui.undo`. Two small
  modules do not show it. Hence `undo_last`, `put_back_picked` and `go_to_file`.
- **A closure cannot use a `_e` or `_env` of the function round it**: the C made for a
  closure has locals of those names. A string `_e` crashes, a number reads back wrong,
  and `_env` does not compile. (To 0.1029.0; mended in Aether, not yet
  released.) Grove gives the inner one another name.

- **A closure is taken where a plain `ptr` is wanted**, without a word: `register(c, ...,
  || { ... })` for a parameter that is to be a `ui.command(...)` compiles, and crashes
  when it is used as one.

## aether-ui

### Menus and keys

- **On a Mac with no window up (`AETHER_UI_HEADLESS`), a grid that had the focus goes on
  taking the arrows with a sheet up.** On Linux it no longer does. `sheet_show` puts the
  focus elsewhere; without that, `spec_keys` fails on a Mac.

### Grids, tabs and panes

- **Icons in cells cost time on Windows**: jumping a screenful in a folder of mixed
  kinds takes 128 ms on the lab machine there, and 57 without them.

### The driver, for tests

- **On Linux a headless window is never put up**, so nothing can be dropped on it, and no
  real key reaches it. `run_tests.sh` uses a virtual screen. `/focus` marks a field without real keys reaching it, and
  `/canvas/{id}/pixel` for one in a sheet needs `w` and `h`.
