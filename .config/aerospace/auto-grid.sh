#!/bin/bash
# Called from the on-window-detected callback in aerospace.toml.
# When the new window makes exactly 4 tiling windows on the focused workspace,
# arrange them as a 2x2 grid (two columns, two windows each).
PATH="/opt/homebrew/bin:$PATH"

new="${AEROSPACE_WINDOW_ID:-$(aerospace list-windows --focused --format '%{window-id}')}"
# AeroSpace commands target $AEROSPACE_WINDOW_ID instead of the focused window
# while it is set, which breaks the focus + join-with sequence below.
unset AEROSPACE_WINDOW_ID
ws=$(aerospace list-workspaces --focused)

tiling=$(aerospace list-windows --workspace "$ws" --format '%{window-id} %{window-layout}' | grep -v ' floating$')

# Only react to a new tiling window that lives on the focused workspace
echo "$tiling" | grep -q "^$new " || exit 0
[ "$(echo "$tiling" | grep -c .)" -eq 4 ] || exit 0

# Pair windows against the root orientation: side by side root -> stack pairs
# vertically, stacked root -> put pairs side by side. Leave accordion alone.
case "$(aerospace list-workspaces --focused --format '%{workspace-root-container-layout}')" in
    h_tiles) dir=left ;;
    v_tiles) dir=up ;;
    *) exit 0 ;;
esac

aerospace flatten-workspace-tree --workspace "$ws"
aerospace focus --dfs-index 1 && aerospace join-with "$dir"
aerospace focus --dfs-index 3 && aerospace join-with "$dir"
aerospace focus --window-id "$new"
