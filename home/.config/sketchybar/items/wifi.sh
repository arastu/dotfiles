#!/usr/bin/env bash
# Wi-Fi — symbol + last octet of the IP; click copies the full IP (plugins/wifi.sh).
sketchybar --add item wifi right \
  --set wifi icon.padding_left=8 \
    script="$PLUGIN_DIR/wifi.sh" click_script="$PLUGIN_DIR/wifi.sh click" \
  --subscribe wifi wifi_change system_woke
