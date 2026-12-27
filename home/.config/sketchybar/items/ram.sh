#!/usr/bin/env bash
# RAM — used percentage, secondary level (plugins/ram.sh).
sketchybar --add item ram right \
  --set ram icon="$ICON_RAM" icon.color="$TEXT2" icon.padding_left=8 label.color="$TEXT2" \
    update_freq=5 script="$PLUGIN_DIR/ram.sh" click_script="open -a 'Activity Monitor'"
