#!/usr/bin/env bash
# Apple logo — leading item of the navigation surface; click reloads every item.
sketchybar --add item apple left \
  --set apple icon="$ICON_APPLE" icon.font="$ICON_FONT:Medium:15.0" \
    icon.padding_left=11 icon.padding_right=9 label.drawing=off \
    script="$PLUGIN_DIR/hover.sh" click_script="sketchybar --update"
