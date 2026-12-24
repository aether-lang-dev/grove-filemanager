# Grove

A desktop file explorer for macOS, Linux and Windows, written in
[Aether](https://github.com/aether-lang-dev/aether) with
[aether-ui](https://github.com/aether-lang-dev/aether-ui). MIT licensed.

## What it does

- **Tabs and two panes.** Tabs can be pinned, locked, renamed, dragged,
  reopened and kept as named sets. The window splits in two, with copy and
  move across.
- **Ways to look at a folder:** details, list, icons in four
  sizes and tiles, with pictures as themselves, a tree in the grid, a flat view
  of everything below, a gallery, and a disk map (a cushioned treemap beside an
  outline). A layout can be saved for a folder and the ones below it.
- **A preview** of text, Markdown, pictures and bytes.
- **A filter** that narrows the folder as you type, with or without accents,
  capitals, the start and the end of the name counting, or `*` and `?`.
- **Search** by name, contents, size and date, with searches that can be saved.
- **Copies and moves in a queue** that can be paused, stopped and undone, and
  up to three queues side by side when they are for different disks. What
  is stopped leaves nothing half made. Files go to a trash and can be put back.
- **Tools:** rename many, synchronise two folders, find duplicates, checksums,
  compare two files, make and extract zip and tar.gz, and look into an archive
  as if it were a folder.
- **Places to keep things:** bookmarks, a stash of files from many folders,
  saved selections, and tags.
- **Light and dark**, following the system or not, with seven accents and an
  editor for a theme of your own.
- **A command palette** (Cmd+Shift+P) with every command in it by name.

`Cmd` here is Ctrl on Linux and Windows.

## Build and run

It needs Aether 0.1025.0 or later (`ae version install v0.1025.0`, then
`ae version use v0.1025.0`).

```sh
git submodule update --init ext/aether-ui
./run.sh                  # opens your home folder
./run.sh /some/folder
```

That is a quick build, for working on Grove. `AETHER_UI_OPT=-O2 ./build.sh`
takes five times as long and checksums big files up to six times as fast.

Windows needs MSYS2, and the same commands are typed in its shell.

## Make it yours

The configuration is a program in the same language: there is no settings file
to write. [`my-explorer.ae`](my-explorer.ae) is an example with places, keys,
colour rules and actions of its own:

```sh
./build.sh my-explorer.ae && ./build/my-explorer
```

What is changed in the window (tabs, columns, the look) is remembered in
`~/.config/grove/state.json`. The one before it is
kept beside it as `state.json.prev`, and is used, and said to be, if the file
is ever damaged. Delete `state.json` to start afresh.

## Tests

```sh
./run_tests.sh             # everything
./run_tests.sh unit        # without a window
./run_tests.sh ui search   # the window specs whose name holds "search"
```

The window specs drive the real program. All of them work in a temporary
folder, with a trash and a state file of their own.

## Reading further

- [`STATUS.md`](STATUS.md): what is done, what is left, and where each idea
  came from.
- [`PROGRESS.md`](PROGRESS.md): the same, step by step, with pictures.
- [`GAPS.md`](GAPS.md): what Aether and aether-ui cannot do yet.
- [`PROMPT.md`](PROMPT.md) and [`PLAN.md`](PLAN.md): the target, and the plan
  it was built to.
- [`NOTICE`](NOTICE): whose work it draws on.
- [`inputs/`](inputs/): the file managers that came before. Four are
  submodules (`git submodule update --init`), and two, being GPL, are there
  as notes only. `inputs/fetch-pictures.sh` fetches their pictures.
