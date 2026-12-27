#!/usr/bin/env bash
# Now playing — album-art tile + "Title · Artist" (Apple Music / Spotify).
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
source "$CONFIG_DIR/icons.sh"
SB=/opt/homebrew/bin/sketchybar
STATE="$HOME/.cache/sketchybar_playing_app"

if [ "$1" = "click" ]; then
  app="$(cat "$STATE" 2>/dev/null)"; [ -n "$app" ] && open -a "$app"; exit 0
fi

query() {
  osascript 2>/dev/null <<EOF
try
  if application "$1" is running then
    tell application "$1"
      if player state is playing then
        set t to ""
        set a to ""
        try
          set t to name of current track
        end try
        try
          set a to artist of current track
        end try
        return t & "|" & a
      end if
    end tell
  end if
end try
return ""
EOF
}

playing=""; info=""
for app in "Music" "Spotify"; do
  info="$(query "$app")"; [ -n "$info" ] && { playing="$app"; break; }
done

if [ -n "$playing" ]; then
  mkdir -p "$(dirname "$STATE")"; printf '%s' "$playing" > "$STATE"
  title="${info%%|*}"; artist="${info#*|}"
  "$SB" --set media drawing=on label="${title}${artist:+ – $artist}"
else
  : > "$STATE" 2>/dev/null
  "$SB" --set media drawing=off
fi
