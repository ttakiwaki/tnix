#!/usr/bin/env bash
# Launch the island-style rofi using the colors from pywal's "colors" file.
# Usage: rofi-island.sh [drun|run|window]   (default: drun)

src="/home/taki/.cache/wal/colors"
out="/home/taki/.cache/rofi-island-colors.rasi"

# pywal's "colors" file is 16 lines: line N is color(N-1)
get() { sed -n "${1}p" "$src"; }

bg=$(get 1)    # color0
fg=$(get 16)   # color15
c0=$(get 1)    # color0
c5=$(get 6)    # color5
c8=$(get 9)    # color8

cat > "$out" <<EOF
* {
    bg:       ${bg}f2;
    bg-alt:   ${c0}cc;
    bg-solid: ${bg};
    fg:       ${fg};
    fg-dim:   ${c8};
    accent:   ${c5};
    accent-soft: ${c5}44;
    border:   ${c5}55;
}
EOF

exec rofi -show "${1:-drun}" -theme /home/taki/.config/rofi/island.rasi
