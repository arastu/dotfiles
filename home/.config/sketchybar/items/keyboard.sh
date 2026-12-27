#!/usr/bin/env bash
# Input source — keyboard symbol + "EN" / "FA", trailing item of the status
# surface (plugins/keyboard.sh). Text + symbol like every other item on this
# surface ("don't mix text and icons across items that share a background").
sketchybar --add item keyboard right \
  --set keyboard icon="$ICON_KEYBOARD" icon.padding_left=6 \
    label="EN" label.font="$FONT:Semibold:12.0" label.padding_right=14 \
    update_freq=1 script="$PLUGIN_DIR/keyboard.sh" \
  --subscribe keyboard system_woke
