#!/usr/bin/env bash
# Workspace cell: focused = label text on a raised lozenge that fades in;
# occupied = secondary label; empty = hidden. One glyph per window (max 4).
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/icon_map.sh"
SB=/opt/homebrew/bin/sketchybar

sid="$1"; [ -z "$sid" ] && exit 0
focused="$(aerospace list-workspaces --focused 2>/dev/null)"
apps="$(aerospace list-windows --workspace "$sid" --format '%{app-name}' 2>/dev/null | head -4)"

icon_strip=""
if [ -n "$apps" ]; then
  while IFS= read -r app; do
    [ -z "$app" ] && continue
    __icon_map "$app"; icon_strip+="${icon_strip:+ }${icon_result}"
  done <<< "$apps"
fi

if [ "$sid" = "$focused" ]; then
  "$SB" --set "space.$sid" drawing=on label="$icon_strip" \
        --animate tanh 14 --set "space.$sid" \
          background.color="$GLASS_HI" background.border_color="$GLASS_HI_RIM" \
          icon.color="$TEXT" label.color="$TEXT"
elif [ -n "$apps" ]; then
  "$SB" --set "space.$sid" drawing=on label="$icon_strip" \
        --animate tanh 14 --set "space.$sid" \
          background.color="$TRANSPARENT" background.border_color="$TRANSPARENT" \
          icon.color="$TEXT2" label.color="$TEXT2"
else
  "$SB" --set "space.$sid" drawing=off \
          background.color="$TRANSPARENT" background.border_color="$TRANSPARENT"
fi
