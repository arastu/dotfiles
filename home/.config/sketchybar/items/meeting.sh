#!/usr/bin/env bash
# Current / next meeting — the one prominent action, in its own tinted capsule;
# hidden when nothing is left today (plugins/meeting.sh). Title is clipped to
# ~16 chars; hovering opens a glass popup with the full title and time range.
sketchybar --add item meeting right \
  --set meeting icon="$ICON_VIDEO" icon.color="$LAVENDER" icon.padding_left=12 icon.padding_right=6 \
    label.font="$FA_FONT:SemiBold:13.0" label.max_chars=34 label.padding_right=14 \
    drawing=off updates=on update_freq=60 \
    popup.align=center \
    script="$PLUGIN_DIR/meeting.sh" click_script="$PLUGIN_DIR/meeting.sh click" \
  --subscribe meeting system_woke \
  --add item meeting.detail popup.meeting \
  --set meeting.detail icon="$ICON_VIDEO" icon.color="$LAVENDER" icon.padding_left=14 \
    label.font="$FA_FONT:SemiBold:13.0" label.padding_right=16 \
    click_script="$PLUGIN_DIR/meeting.sh click"
