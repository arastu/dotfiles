#!/usr/bin/env bash
# Next calendar meeting today — "in X min" countdown + title (static).
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

SB=/opt/homebrew/bin/sketchybar
IB=/opt/homebrew/bin/icalBuddy

raw="$("$IB" -npn -nc -nrd -b "" \
        -eep "notes,url,location,attendees,priority,uid" \
        -df "%Y-%m-%d" -tf "%H:%M" -n -li 1 eventsToday 2>/dev/null)"

if [ -z "$raw" ] || echo "$raw" | grep -qi "No calendars\|error"; then
  "$SB" --set meeting drawing=off
  exit 0
fi

title="$(printf '%s\n' "$raw" | sed -n '1p' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
ev_date="$(printf '%s\n' "$raw" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
ev_time="$(printf '%s\n' "$raw" | grep -oE '[0-9]{2}:[0-9]{2}' | head -1)"
[ -z "$title" ] && { "$SB" --set meeting drawing=off; exit 0; }

# Live relative countdown.
rel=""; color="$SAPPHIRE"
if [ -n "$ev_date" ] && [ -n "$ev_time" ]; then
  ev_epoch="$(date -j -f "%Y-%m-%d %H:%M" "$ev_date $ev_time" +%s 2>/dev/null)"
  now_epoch="$(date +%s)"
  if [ -n "$ev_epoch" ]; then
    d=$(( (ev_epoch - now_epoch) / 60 ))
    if   [ "$d" -le 0 ];  then rel="now";         color="$RED"
    elif [ "$d" -lt 60 ]; then rel="in ${d} min"; [ "$d" -le 10 ] && color="$RED"
    else h=$((d/60)); m=$((d%60))
         if [ "$m" -eq 0 ]; then rel="in ${h}h"; else rel="in ${h}h ${m}m"; fi
    fi
  fi
fi

# Static truncation.
[ "${#title}" -gt 24 ] && title="${title:0:23}…"

label="$title"
[ -n "$rel" ] && label="$rel  ·  $title"
"$SB" --set meeting drawing=on icon="$ICON_CALENDAR" icon.color="$color" label="$label"
