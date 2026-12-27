#!/usr/bin/env bash
# Persian date — "۲۹ مهر" (plugins/pcal.sh), Vazirmatn label, secondary level.
sketchybar --add item pcal right \
  --set pcal icon="$ICON_CALENDAR_FA" icon.color="$TEXT2" icon.padding_left=8 label="۱ تیر" \
    label.font="$FA_FONT:SemiBold:13.0" label.color="$TEXT2" label.padding_right=10 \
    update_freq=300 script="$PLUGIN_DIR/pcal.sh" click_script="open -a Roozegar"
