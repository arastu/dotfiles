#!/usr/bin/env bash
# Bluetooth — power-state icon.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar
state="$(system_profiler SPBluetoothDataType 2>/dev/null | awk -F': ' '/State:/{print $2; exit}')"
if [ "$state" = "On" ]; then
  "$SB" --set bluetooth icon="$ICON_BT" icon.color="$BLUE"
else
  "$SB" --set bluetooth icon="$ICON_BT_OFF" icon.color="$TEXT3"
fi
