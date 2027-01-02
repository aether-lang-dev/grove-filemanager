# GAPS.md — what Aether and aether-ui still lack

What Grove needs and cannot have yet. None of it is worked round with C. What has
been mended is taken out; `git log GAPS.md` has it.

Looked at again on 2027-01-02, against aether-ui `10c859b4` and Aether 0.1060.0.

## Aether

- **The trash**: `fs.trash(path)` and `fs.trash_restore(id)`, so that Finder's Put Back
  knows, and a file on another disk is not copied to this one to go. Design:
  `docs/design/fs-trash.md` in Aether's pull request.
- **Setting a file's date**: `fs.set_mtime(path, seconds)`. Copies are dated now.
- **When a file was made**, in `fs.Stat`, for a Created column.
- **`fs.copy_tree` and links**: one to a file is copied as the file, one to a folder
  stops it, and attributes are left behind. Grove has its own (`copying`).
- **`nobrowse` in `fs.mount_options`**, for the disks Finder does not show.
- **Word of a drive coming or going**. Grove keeps asking `fs.mounts()`.
- **`fs.watch_open` for all that is below a folder**, not it alone, for the disk map.
- **Zip with permissions, dates and links**, as `std.tar` has.
- **gzip in pieces, or with a bound**: it is inflated whole, in memory.
- **A closure given where a plain `ptr` is wanted** compiles, and crashes when used.

## aether-ui

- **The words of a Markdown page cannot be selected**, so none can be copied out of
  the preview but from its source. Asked for on 2027-01-02.
- **A menu item has no picture**: `PROMPT.md` asks for them, and the toolbar's own,
  drawn here, would do.
