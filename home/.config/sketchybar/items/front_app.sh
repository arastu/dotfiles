#!/usr/bin/env bash
# Front app — trailing item of the navigation surface, after a fixed spacer:
# glyph + name (plugins/front_app.sh maps the app name to a glyph).
sketchybar --add item front_app left \
  --set front_app icon.font="$APP_FONT" \
    icon.padding_left=4 icon.padding_right=7 \
    label.font="$FONT:Semibold:13.0" label.padding_right=14 \
    script="$PLUGIN_DIR/front_app.sh" \
  --subscribe front_app front_app_switched
