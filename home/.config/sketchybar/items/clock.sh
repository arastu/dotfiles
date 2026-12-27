#!/usr/bin/env bash
# Date and time — "Mon 22 Jun  23:20" (plugins/clock.sh).
sketchybar --add item clock right \
  --set clock icon="$ICON_CALENDAR" icon.padding_left=8 \
    label.font="$FONT:Semibold:13.0" label.padding_right=10 \
    update_freq=10 script="$PLUGIN_DIR/clock.sh" click_script="open -a Calendar" \
  --subscribe clock system_woke
