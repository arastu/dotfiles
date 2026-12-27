#!/usr/bin/env bash
# Invisible watcher: reloads the bar when the system appearance (light / dark)
# or "Reduce transparency" changes, so the glass variant follows the system.
sketchybar --add item appearance right \
  --set appearance drawing=off updates=on update_freq=15 \
    script="$PLUGIN_DIR/appearance.sh" \
  --subscribe appearance system_woke
