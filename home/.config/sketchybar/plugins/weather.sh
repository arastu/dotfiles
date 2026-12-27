#!/usr/bin/env bash
# Weather — temp + condition glyph via wttr.in.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar

out="$(curl -fsS --max-time 8 'wttr.in/?format=%t|%C' 2>/dev/null)"
if [ -z "$out" ] || [ "$out" = "|" ]; then "$SB" --set weather drawing=off; exit 0; fi
temp="${out%%|*}"; cond="${out#*|}"; temp="${temp#+}"; temp="${temp%C}"
c="$(echo "$cond" | tr '[:upper:]' '[:lower:]')"
hour="$(date +%H)"; night=0; { [ "$hour" -lt 6 ] || [ "$hour" -ge 19 ]; } && night=1
case "$c" in
  *thunder*|*storm*)                  icon="$ICON_W_STORM" ;;
  *snow*|*sleet*|*blizzard*|*ice*)    icon="$ICON_W_SNOW" ;;
  *heavy*rain*|*torrent*|*downpour*)  icon="$ICON_W_POUR" ;;
  *rain*|*drizzle*|*shower*)          icon="$ICON_W_RAINY" ;;
  *fog*|*mist*|*haze*|*smoke*)        icon="$ICON_W_FOG" ;;
  *overcast*|*cloud*)                 icon="$ICON_W_CLOUDY" ;;
  *partly*|*partial*)                 icon="$ICON_W_PARTLY" ;;
  *clear*|*sun*)  [ "$night" -eq 1 ] && icon="$ICON_W_NIGHT" || icon="$ICON_W_SUNNY" ;;
  *)              [ "$night" -eq 1 ] && icon="$ICON_W_NIGHT" || icon="$ICON_W_PARTLY" ;;
esac
"$SB" --set weather drawing=on icon="$icon" icon.color="$YELLOW" label="$temp"
