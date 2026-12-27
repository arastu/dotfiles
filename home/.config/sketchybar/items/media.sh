#!/usr/bin/env bash
# Now playing — "♪ title – artist", a transient capsule shown only while music plays (plugins/media.sh).
sketchybar --add item media left \
  --set media icon="$ICON_MUSIC" icon.padding_left=12 icon.padding_right=6 \
    label.font="$FONT:Medium:13.0" label.max_chars=48 label.padding_right=14 \
    drawing=off updates=on update_freq=5 \
    script="$PLUGIN_DIR/media.sh" click_script="$PLUGIN_DIR/media.sh click" \
  --subscribe media system_woke
