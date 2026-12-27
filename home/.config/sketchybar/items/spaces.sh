#!/usr/bin/env bash
# AeroSpace workspaces — "number + app glyphs" per workspace inside the
# navigation surface. The focused one is a raised lozenge (selection indicator,
# like a system tab bar); occupied = secondary label, empty = hidden.
# plugins/aerospace.sh animates the lozenge in and out.
# aerospace.toml fires this event on every workspace switch; it has to exist
# before an item can subscribe to it. updates=on: the defaults say
# when_shown, which would stop a hidden (empty) workspace from ever coming back.
sketchybar --add event aerospace_workspace_change
# AeroSpace may still be starting; retry a few times before giving up.
SPACE_SIDS=($(aerospace list-workspaces --all 2>/dev/null))
for _try in 1 2 3 4 5; do
  [ "${#SPACE_SIDS[@]}" -gt 0 ] && break; sleep 0.4
  SPACE_SIDS=($(aerospace list-workspaces --all 2>/dev/null))
done
for sid in "${SPACE_SIDS[@]}"; do
  sketchybar --add item "space.$sid" left \
    --set "space.$sid" icon="$sid" icon.font="$FONT:Semibold:13.0" icon.color="$TEXT2" \
      icon.padding_left=9 icon.padding_right=5 \
      label.font="$APP_FONT" label.color="$TEXT2" label.padding_left=0 label.padding_right=9 \
      padding_left=2 padding_right=2 \
      background.drawing=on \
      drawing=off updates=on \
      click_script="aerospace workspace $sid" \
      script="$PLUGIN_DIR/aerospace.sh $sid" \
    --subscribe "space.$sid" aerospace_workspace_change front_app_switched
done
