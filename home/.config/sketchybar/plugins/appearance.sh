#!/usr/bin/env bash
# Reload when the appearance the bar was built for no longer matches the system.
now="$(defaults read -g AppleInterfaceStyle 2>/dev/null || echo Light)"
reduce="$(defaults read com.apple.universalaccess reduceTransparency 2>/dev/null || echo 0)"
STATE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/appearance"
mkdir -p "$(dirname "$STATE")"
cur="$now/$reduce"
if [ -f "$STATE" ] && [ "$(cat "$STATE")" != "$cur" ]; then
  printf '%s' "$cur" > "$STATE"
  exec /opt/homebrew/bin/sketchybar --reload
fi
printf '%s' "$cur" > "$STATE"
