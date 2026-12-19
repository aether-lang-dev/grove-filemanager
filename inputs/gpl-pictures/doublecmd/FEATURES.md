# Double Commander: what the user experiences

A two-panel "orthodox" file manager in the Total Commander tradition, on
Windows, Linux and macOS. Two file lists side by side; the one with the
cursor is the source, the other the target, so every copy or move has an
obvious destination. Keyboard first: F-keys across the bottom, a command
line under the panels, and every action a named command that can be bound
to a key or run by name. Loved for density, speed, and for carrying its
own viewer, diff, multi-rename and folder sync so you rarely leave it.

Screenshots: `MainWindow.png`, `MainWindowDark.png` (the two panels),
`CompareFiles.png`, `SyncDirs.png`, `MultiRename.png`, `FindFiles.png`,
`Options.png`, `PackFiles.png`, `Checksum.png`, `Splitter.png`.

## The experiences worth re-imagining

- **Source and target.** The other panel is always where a copy lands; one
  key copies "over there". Swap panels, make target equal source, send the
  folder under the cursor across.
- **Flat view.** One toggle flattens a folder and everything under it into
  one sortable list, ready to select by type and act on in bulk.
- **Queued, pausable transfers.** Long copies go into numbered queues and
  run one after another; a floating window pauses, reorders or cancels them.
- **Synchronise directories.** Two trees compared row by row, a glyph per
  row saying which side is newer, same, different or missing; flip a row's
  direction or mark it for deletion, then apply the lot at once.
- **Multi-rename with a live preview.** Type a pattern of name, counter,
  date and extension tokens plus find-and-replace, and every old name and
  new name updates as you type; patterns saved as presets.
- **Quick filter as you type**, inside the panel, with match-start,
  match-end, case and accent toggles.
- **Tab locks with variations:** a locked tab that may still browse, or
  one that opens folders in new tabs rather than moving away.
- **The stash:** a basket you drop files into from many folders, then act
  on together.
- Also: a folder hotlist with submenus, saved tab sets, synchronous
  navigation of both panels, select-by-same-extension, save and restore a
  selection, a viewer with text/hex/image modes, archives browsed as
  folders, checksums, split and combine, find duplicates, search results
  fed back into a panel.
