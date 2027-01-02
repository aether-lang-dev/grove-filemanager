# Grove

A file manager for macOS, Linux and Windows. It is careful with your files, quick
in big folders, and the same on all three.

![A project folder in Grove: tabs along the top, files with their sizes, dates and tags, and the selected README shown as a page beside them](docs/grove.png)

Places, bookmarks and disks are on the left, and what is selected is shown on the
right: Markdown as a page, pictures, text, or the bytes of anything else. Folders
open in tabs, which come back the next time, and a set of them can be one bookmark.

## Careful with your files

![Two panes, a paused copy of 3.5 GB between them, and a second one waiting for it](docs/copying.png)

- **Nothing is written until the whole batch has been looked at.** If something is in
  the way of forty files, you are asked once, before the first is copied.
- **A copy is whole or it is not there.** Each file is written under a name of its
  own and put in its place last. Stop a job half way, and the half file goes.
- **Jobs wait in a queue** you can see, pause, reorder and stop. Up to three queues
  run side by side, for when the disks are different ones.
- **Undo works on files**: copies, moves, renames, and what went to the trash. It
  will not write over something that has turned up since.

## See where the space went

![A disk map: the folders in an outline, every file as a cushioned tile, and a list of kinds with their colours](docs/disk-map.png)

Every file below a folder is a tile as big as it is, with its kind for a colour.
Click a tile to find it, or a kind to light up all of them. Trash something here and
the map follows. 314,000 files were read in 4.5 seconds.

## Look at a folder the way that suits it

![Twelve landscapes in the gallery, in the dark theme](docs/pictures.png)

Details, a list, icons, tiles or a gallery; a tree you open in place, or everything
below as one flat list. Sort by several columns, group by kind, date, size,
extension or tag. A layout can be kept for one folder and those below it. Light,
dark, seven accents, or a theme of your own.

## Tools you would otherwise go and find

![Renaming twelve pictures: what they are called now, and what they will be](docs/rename.png)

- **Rename many** with a pattern, find and replace, a counter or a formula. You see
  every new name before anything has it.
- **Columns of your own**: a title and a formula, such as `if(size > 10 MB, "big", "")`
  or `age`, the days since a file was changed. They sort like the others.
- **Compare two files**, side by side.
- **Synchronise two folders**, row by row. It never deletes unless you say so, and
  what it replaces goes to the trash.
- **Find duplicates** by their contents. One of each set is always kept.
- **Checksums**: make them, or check a download against one.
- **Archives**: look into a zip, tar or tar.gz as if it were a folder, take files
  out, or make one.
- **Search** by name, contents, size and date, and keep the searches you repeat.
- **Tags**, kept on the files themselves. Click one in the sidebar for every file that
  has it, in whatever folder.
- **Get Info** (Cmd+I): the exact size, the dates, and permissions you can change and undo.
- **Works with your other apps**: drag files out to them and in from them, copy or cut
  here and paste there, and open a file with whichever program you choose. Grove
  remembers it for that kind of file.
- **The stash**: put files aside from many folders, then copy or move them together.

![Two versions of a Python file side by side, with what was added in green and what was changed in yellow](docs/compare.png)

Every command is in the palette by name: Cmd+Shift+P, or Ctrl+Shift+P on Linux and
Windows. Any of them can be given another key.

## Quick in big folders

A folder of 102,000 files is listed, sorted and ready in under a fifth of a second
(168 ms, on an M6 Mac), and searched by name in 65 ms. The window stays yours
meanwhile: reading, copying, searching and adding up are done beside it.

## What it does not do yet

Grove is young. Before you move in:

- **There is no installer.** You build it, which is a few commands, below.
- **The trash is Grove's own affair.** It is the folder `.Trash` in your home, which is
  also the Mac's, but neither Finder's Put Back nor the Recycle Bin knows what Grove
  put there; Grove's Put Back does. A file on another disk is copied over to it.
- **Tags are Grove's too**, not Finder's.
- **A copy is dated when it was made**, not when the original was.
- **Windows has had the least use.** It passes the tests there, and has not been
  lived in.

[`GAPS.md`](GAPS.md) has the rest, and what each is waiting for.

## Build and run

You need git, a C compiler and [Aether](https://github.com/aether-lang-dev/aether)
0.1062.0 or later (`ae version install v0.1062.0`, then `ae version use v0.1062.0`).
Linux needs GTK 4 as well, and Windows needs MSYS2, in whose shell these are typed.

```sh
git clone https://github.com/aether-lang-dev/grove-filemanager
cd grove-filemanager
git submodule update --init --recursive ext/aether-ui
./run.sh                  # opens your home folder
./run.sh /some/folder
```

That is a quick build. `AETHER_UI_OPT=-O2 ./build.sh` takes five times as long, and
checksums big files up to six times as fast.

## Make it yours

Much can be changed in the window, and is remembered: tabs, columns, keys, the look.
For the rest, your configuration is a short program:

```
import explorer (*)

main() {
    explorer("My Files") {
        start_in("~/Projects")
        place("Work", "~/work")
        key("Cmd+Shift+U", "view.folder_sizes")
        colour_rule("*.log", "color: #6b7280")
        own_column("Days Old", "age")
        action("tools.terminal", "Open in Terminal", "Ctrl+Alt+T",
               "terminal", "cd \${sel.dir}")
    }
}
```

[`my-explorer.ae`](my-explorer.ae) is a longer one, with a word on each thing it does:

```sh
./build.sh my-explorer.ae && ./build/my-explorer
```

What you change in the window is kept in `~/.config/grove/state.json`, with the one
before it beside it as `state.json.prev`, which is used, and said to be, if the file
is ever damaged. Delete `state.json` to start afresh.

## Tests

```sh
./run_tests.sh             # everything
./run_tests.sh unit        # without a window
./run_tests.sh ui search   # the window specs whose name holds "search"
```

The window specs drive the real program. All of them work in a temporary
folder, with a trash and a state file of their own.

## How it was made

Grove is written in Aether, with [aether-ui](https://github.com/aether-lang-dev/aether-ui)
for its windows, and mostly by coding agents: Qwen first, then Claude. It learnt from
six file managers that came before it; [`NOTICE`](NOTICE) says whose work it draws on.
MIT licensed.

- [`STATUS.md`](STATUS.md): what is done, what is left, and where each idea came from.
- [`PROGRESS.md`](PROGRESS.md): the same, step by step, with more pictures.
- [`PROMPT.md`](PROMPT.md) and [`PLAN.md`](PLAN.md): the target, and the plan.
- [`inputs/`](inputs/): the file managers that came before. Four are submodules
  (`git submodule update --init`), and two, being GPL, are there as notes only.
- [`tools/readme/`](tools/readme/): makes the pictures above. The files in them are
  made up.
