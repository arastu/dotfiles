#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/icon_map.sh"

app="${INFO:-$(aerospace list-windows --focused --format '%{app-name}' 2>/dev/null | head -1)}"
[ -z "$app" ] && exit 0

__icon_map "$app"
sketchybar --set front_app icon="$icon_result" label="$app"
