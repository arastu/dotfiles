#!/usr/bin/env bash
# Current / next meeting, MeetingBar style (icalBuddy).
#   in progress  →  "Title · 23m left"   (peach)
#   starting soon→  "Title · in 5m"      (yellow, ≤ 10 min)
#   later today  →  "Title · 14:00"      (lavender)
#   nothing left →  hidden
# Click joins the meeting link found in the event URL or notes, else opens Calendar.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar
ICAL=/opt/homebrew/bin/icalBuddy
STATE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/meeting_url"

if [ "$1" = "click" ]; then
  url="$(cat "$STATE" 2>/dev/null)"
  if [ -n "$url" ]; then open "$url"; else open -a Calendar; fi
  exit 0
fi
HOVER_NOEXIT=1; source "$CONFIG_DIR/helpers/hover.sh"   # only defines hover_on / hover_off
case "$SENDER" in
  mouse.entered) hover_on meeting;  "$SB" --set meeting popup.drawing=on; exit 0 ;;
  mouse.exited)  hover_off meeting; "$SB" --set meeting popup.drawing=off; exit 0 ;;
esac

MAXT=16   # title chars shown in the bar before "…"; the popup has the full title
clip() { local t="$1"; (( ${#t} > MAXT )) && printf '%s…' "${t:0:MAXT-1}" || printf '%s' "$t"; }
hm() { printf '%02d:%02d' $(($1/60)) $(($1%60)); }

to_min() { echo $(( 10#${1%%:*} * 60 + 10#${1##*:} )); }
now=$(to_min "$(date +%H:%M)")

# One line per event: "@@HH:MM - HH:MM<TAB>Title<TAB>url/notes…" (notes folded).
events="$($ICAL -nc -nrd -ea -npn -iep "datetime,title,url,notes" -po "datetime,title,url,notes" \
  -eep "attendees,location" -df "" -tf "%H:%M" -b "@@" -ps "|\t|" eventsToday 2>/dev/null \
  | awk '/^@@/{if(l)print l; l=$0; next}{l=l" "$0} END{if(l)print l}')"

cur_title=""; cur_start=0; cur_end=99999; cur_extra=""
nxt_title=""; nxt_start=99999; nxt_end=0; nxt_extra=""
while IFS=$'\t' read -r when title extra; do
  when="${when#@@}"
  [[ "$when" =~ ^([0-9]{2}:[0-9]{2})\ -\ ([0-9]{2}:[0-9]{2}) ]] || continue
  s=$(to_min "${BASH_REMATCH[1]}"); e=$(to_min "${BASH_REMATCH[2]}")
  if (( s <= now && now < e )); then
    (( e < cur_end )) && { cur_title="$title"; cur_start=$s; cur_end=$e; cur_extra="$extra"; }
  elif (( s > now && s < nxt_start )); then
    nxt_title="$title"; nxt_start=$s; nxt_end=$e; nxt_extra="$extra"
  fi
done <<< "$events"

find_url() {
  grep -oE 'https?://[^[:space:]<>"]+' <<< "$1" \
    | grep -E 'zoom\.us|meet\.google|teams\.(microsoft|live)|webex|skype|whereby|around\.co|gather\.town' \
    | head -1
}
fmt() { local m=$1; (( m >= 60 )) && printf '%dh%02dm' $((m/60)) $((m%60)) || printf '%dm' "$m"; }

mkdir -p "$(dirname "$STATE")"
if [ -n "$cur_title" ]; then
  label="$(clip "$cur_title") · $(fmt $((cur_end - now))) left"; color="$PEACH"; extra="$cur_extra"
  detail="$cur_title   $(hm $cur_start) – $(hm $cur_end)"
elif [ -n "$nxt_title" ]; then
  d=$((nxt_start - now))
  if (( d <= 10 )); then label="$(clip "$nxt_title") · in $(fmt $d)"; color="$YELLOW"
  else label="$(clip "$nxt_title") · $(hm $nxt_start)"; color="$LAVENDER"; fi
  extra="$nxt_extra"
  detail="$nxt_title   $(hm $nxt_start) – $(hm $nxt_end)"
else
  : > "$STATE"; "$SB" --set meeting drawing=off popup.drawing=off; exit 0
fi

url="$(find_url "$extra")"; [ -z "$url" ] && url="$(grep -oE 'https?://[^[:space:]<>"]+' <<< "$extra" | head -1)"
printf '%s' "$url" > "$STATE"
"$SB" --set meeting drawing=on icon.color="$color" label="$label" \
      --set meeting.detail label="$detail"
