#!/usr/bin/env bash
# CPU — load percentage, secondary level; leading item of the status surface (plugins/cpu.sh).
sketchybar --add item cpu right \
  --set cpu icon="$ICON_CPU" icon.color="$TEXT2" icon.padding_left=12 label.color="$TEXT2" \
    update_freq=5 script="$PLUGIN_DIR/cpu.sh" click_script="open -a 'Activity Monitor'"
