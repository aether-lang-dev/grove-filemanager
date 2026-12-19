#!/bin/sh
# Fetches the input pictures that are not kept in git: FileExplorer's README
# screenshots, Double Commander's gallery, and Explorer++'s manual
# screenshots (taken from a sparse checkout of its Documentation folder
# only; the checkout is deleted afterwards, no source is kept).
set -e
cd "$(dirname "$0")"

mkdir -p FileExplorer-screenshots
for f in AddColumn BatchRename CombinedView ConditionalFormatting CustomColumns \
         CustomMenuExpression CustomMenuItems DragDropSupport ExcelFiltering \
         ExtensionManager FilterEditor Printing RowNumber SaveLoadLayout \
         TabbedBrowsing Tags1 Tags2 TreeViewSort VSDarkTheme WindowsContextMenu; do
  [ -f "FileExplorer-screenshots/$f.png" ] || curl -sfL -o "FileExplorer-screenshots/$f.png" \
    "https://github.com/omeryanar/Resources/blob/master/FileExplorer/$f.png?raw=true"
done

for f in MainWindow MainWindowDark CompareFiles SyncDirs MultiRename FindFiles \
         Options PackFiles Checksum Splitter; do
  [ -f "gpl-pictures/doublecmd/$f.png" ] || curl -sfL -o "gpl-pictures/doublecmd/$f.png" \
    "https://doublecmd.sourceforge.io/gallery/images/$f.png"
done

if ! ls gpl-pictures/explorerplusplus/*.png >/dev/null 2>&1; then
  tmp=$(mktemp -d)
  git clone -q --depth 1 --filter=blob:none --sparse \
    https://github.com/derceg/explorerplusplus.git "$tmp/e"
  (cd "$tmp/e" && git sparse-checkout set Documentation/User/Sphinx/_static/images)
  img="$tmp/e/Documentation/User/Sphinx/_static/images"
  for d in pane_tabs mnu_view nav mnu_file mnu_edit mnu_actions mnu_selection mnu_tools toolbars; do
    for f in "$img/$d"/*; do cp "$f" "gpl-pictures/explorerplusplus/${d}__$(basename "$f")"; done
  done
  rm -rf "$tmp"
fi
echo "pictures in place"
