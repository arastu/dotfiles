#!/usr/bin/env bash
# CPU load across all cores, as a percentage.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
SB=/opt/homebrew/bin/sketchybar
cores="$(sysctl -n hw.ncpu)"
load="$(ps -A -o %cpu | awk -v c="$cores" 'NR>1{s+=$1} END{printf "%.0f", s/c}')"
[ -z "$load" ] && load=0; [ "$load" -gt 100 ] && load=100
"$SB" --set cpu label="${load}%"
