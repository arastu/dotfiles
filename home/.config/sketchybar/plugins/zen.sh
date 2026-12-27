#!/usr/bin/env bash
# Zen mode: hide everything but workspaces, front app, clock and battery.
#   zen.sh          toggle        zen.sh on | off     force
# State lives in ~/.cache/sketchybar/zen so a reload keeps the mode.
# Bound to alt-shift-z in aerospace.toml.
SB=/opt/homebrew/bin/sketchybar
STATE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/zen"
mkdir -p "$(dirname "$STATE")"

mode="$1"
if [ -z "$mode" ]; then
  [ -f "$STATE" ] && mode=off || mode=on
fi

QUIET=(media cpu ram wifi keyboard pcal)

if [ "$mode" = on ]; then
  for i in "${QUIET[@]}"; do "$SB" --set "$i" drawing=off; done
  touch "$STATE"
else
  for i in "${QUIET[@]}"; do "$SB" --set "$i" drawing=on; done
  # weather and media decide for themselves whether they have anything to show
  "$SB" --set weather drawing=off --set media drawing=off --update
  rm -f "$STATE"
fi
