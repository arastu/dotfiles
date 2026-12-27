#!/usr/bin/env bash
# RAM used, as a percentage of physical memory.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
SB=/opt/homebrew/bin/sketchybar
free="$(memory_pressure 2>/dev/null | awk -F': ' '/free percentage/{gsub(/%/,"",$2); print $2; exit}')"
[ -z "$free" ] && free=0
used=$(( 100 - free )); [ "$used" -lt 0 ] && used=0; [ "$used" -gt 100 ] && used=100
"$SB" --set ram label="${used}%"
