#!/usr/bin/env bash
# Input-source (keyboard language) indicator — "EN" / "FA" next to the keyboard symbol.
SB=/opt/homebrew/bin/sketchybar
src="$(defaults read com.apple.HIToolbox AppleCurrentKeyboardLayoutInputSourceID 2>/dev/null)"
case "$src" in
  *Persian*|*Farsi*|*Iranian*) lang="FA" ;;
  *)                           lang="EN" ;;
esac
"$SB" --set keyboard label="$lang"
