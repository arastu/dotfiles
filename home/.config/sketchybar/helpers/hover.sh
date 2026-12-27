#!/usr/bin/env bash
# Hover highlight: "controls come to life when a person interacts with them".
# Source this at the top of a plugin (after colors.sh); it handles
# mouse.entered / mouse.exited for $NAME and exits, and does nothing otherwise.
# Items keep background.drawing=on with a transparent fill so the lozenge can
# fade in and out (sketchybar animates colours, not drawing).
# Set HOVER_NOEXIT=1 before sourcing to only define hover_on / hover_off.
hover_on()  { /opt/homebrew/bin/sketchybar --animate tanh 12 --set "$1" background.color="$GLASS_HI" background.border_color="$GLASS_HI_RIM"; }
hover_off() { /opt/homebrew/bin/sketchybar --animate tanh 12 --set "$1" background.color="$TRANSPARENT" background.border_color="$TRANSPARENT"; }
if [ -z "$HOVER_NOEXIT" ]; then
  case "$SENDER" in
    mouse.entered) hover_on  "$NAME"; exit 0 ;;
    mouse.exited)  hover_off "$NAME"; exit 0 ;;
  esac
fi
