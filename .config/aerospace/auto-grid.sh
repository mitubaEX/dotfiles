#!/bin/bash
# Called from the on-window-detected callback in aerospace.toml.
# Arranges the tiling windows of the focused workspace when a new one appears:
#   3 windows -> one main window + the other two paired next to it
#   4 windows -> 2x2 grid
PATH="/opt/homebrew/bin:$PATH"

new="${AEROSPACE_WINDOW_ID:-$(aerospace list-windows --focused --format '%{window-id}')}"
# AeroSpace commands target $AEROSPACE_WINDOW_ID instead of the focused window
# while it is set, which breaks the focus + join-with sequence below.
unset AEROSPACE_WINDOW_ID
ws=$(aerospace list-workspaces --focused)

tiling=$(aerospace list-windows --workspace "$ws" --format '%{window-id} %{window-layout}' | grep -v ' floating$')

# Only react to a new tiling window that lives on the focused workspace
echo "$tiling" | grep -q "^$new " || exit 0
count=$(echo "$tiling" | grep -c .)
[ "$count" -eq 3 ] || [ "$count" -eq 4 ] || exit 0

# Leave accordion workspaces alone
root=$(aerospace list-workspaces --focused --format '%{workspace-root-container-layout}')
case "$root" in *_tiles) ;; *) exit 0 ;; esac

# Always lay out side by side. The root can silently turn vertical after windows
# of a previous grid are closed, which would stack the new windows as rows.
aerospace flatten-workspace-tree --workspace "$ws"
aerospace layout --workspace "$ws" --root h_tiles
dir=left
if [ "$count" -eq 3 ]; then
    aerospace focus --dfs-index 2 && aerospace join-with "$dir"
else
    aerospace focus --dfs-index 1 && aerospace join-with "$dir"
    aerospace focus --dfs-index 3 && aerospace join-with "$dir"
fi
aerospace focus --window-id "$new"
