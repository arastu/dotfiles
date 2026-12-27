#!/usr/bin/env bash
# Battery — SF battery symbol + % label. Colour only for state: charging, low.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar

info="$(pmset -g batt)"
pct="$(echo "$info" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')"
charging="$(echo "$info" | grep -c 'AC Power')"
[ -z "$pct" ] && { "$SB" --set battery drawing=off; exit 0; }

if   [ "$charging" -eq 1 ]; then icon="$ICON_BATT_CHARGING"
elif [ "$pct" -ge 88 ]; then icon="$ICON_BATT_100"
elif [ "$pct" -ge 63 ]; then icon="$ICON_BATT_75"
elif [ "$pct" -ge 38 ]; then icon="$ICON_BATT_50"
elif [ "$pct" -ge 13 ]; then icon="$ICON_BATT_25"
else                         icon="$ICON_BATT_0"
fi

if   [ "$charging" -eq 1 ]; then color="$TEAL"
elif [ "$pct" -le 20 ];     then color="$RED"
else                             color="$TEXT"
fi

"$SB" --set battery icon="$icon" icon.color="$color" label="${pct}%"
