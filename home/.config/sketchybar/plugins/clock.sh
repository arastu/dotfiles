#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
/opt/homebrew/bin/sketchybar --set clock label="$(date '+%a %d %b  %H:%M')"
