#!/usr/bin/env bash
# Battery — SF battery symbol + percentage (plugins/battery.sh).
sketchybar --add item battery right \
  --set battery icon.font="$ICON_FONT:Medium:15.0" icon.padding_left=8 label.padding_right=10 \
    update_freq=60 script="$PLUGIN_DIR/battery.sh" \
  --subscribe battery power_source_change system_woke
