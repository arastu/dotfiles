#!/usr/bin/env bash
# Volume — speaker icon + % label (scroll to change).
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar

if [ "$SENDER" = "mouse.scrolled" ]; then
  delta="${SCROLL_DELTA:-0}"
  cur="$(osascript -e 'output volume of (get volume settings)')"
  if awk "BEGIN{exit !($delta > 0)}"; then new=$(( cur + 6 )); [ "$new" -gt 100 ] && new=100
  else new=$(( cur - 6 )); [ "$new" -lt 0 ] && new=0; fi
  osascript -e "set volume output volume $new"; VOLUME="$new"
fi

vol="${VOLUME:-$(osascript -e 'output volume of (get volume settings)')}"
muted="$(osascript -e 'output muted of (get volume settings)' 2>/dev/null)"
if [ "$muted" = "true" ] || [ "$vol" -eq 0 ]; then icon="$ICON_VOL_MUTE"
elif [ "$vol" -lt 34 ]; then icon="$ICON_VOL_LOW"
elif [ "$vol" -lt 67 ]; then icon="$ICON_VOL_MID"
else icon="$ICON_VOL_HIGH"; fi

"$SB" --set volume icon="$icon" icon.color="$LAVENDER" label="${vol}%"
