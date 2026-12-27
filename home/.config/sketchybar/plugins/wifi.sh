#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
source "$CONFIG_DIR/icons.sh"

SB=/opt/homebrew/bin/sketchybar

# Resolve the actual Wi-Fi hardware device (e.g. en0)
dev="$(networksetup -listallhardwareports 2>/dev/null \
        | awk '/Wi-Fi|AirPort/{getline; print $2; exit}')"
dev="${dev:-en0}"

# Not connected?
if ! ifconfig "$dev" 2>/dev/null | grep -q 'status: active'; then
  "$SB" --set wifi icon="$ICON_WIFI_OFF" icon.color="$TEXT3" label="off"
  exit 0
fi

ip="$(ipconfig getifaddr "$dev" 2>/dev/null)"
if [ -z "$ip" ]; then
  "$SB" --set wifi icon="$ICON_WIFI_OFF" icon.color="$TEXT3" label="off"
  exit 0
fi

short=".${ip##*.}"   # last octet, e.g. .196

# Click: copy full IP, flash it in green, then collapse back to short form.
if [ "$1" = "click" ]; then
  printf '%s' "$ip" | pbcopy
  "$SB" --set wifi icon="$ICON_WIFI" icon.color="$GREEN" label="$ip"
  ( sleep 2; "$SB" --set wifi icon.color="$TEXT" label="$short" ) &
  exit 0
fi

"$SB" --set wifi icon="$ICON_WIFI" icon.color="$TEXT" label="$short"
