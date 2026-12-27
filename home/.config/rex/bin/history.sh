#!/bin/zsh
# Print the commands in zsh history for "Command History…", newest first and
# without duplicates, one per line with a multi-line command's newlines shown
# as ↵. $1 limits how many (the palette lists at most 2,000).
source "$(dirname "$0")/lib.sh"

histfile=${HISTFILE:-$HOME/.zsh_history}
[[ -r $histfile ]] || { print -u2 "No history at $histfile."; exit 1; }

# Undo zsh's metafication of non-ASCII bytes (0x83 then the byte xor 0x20),
# strip EXTENDED_HISTORY's ": <time>:<duration>;" prefix and join lines that
# continue a multi-line command, then put the newest first and drop repeats.
perl -pe 's/\x83(.)/chr(ord($1) ^ 32)/ges' "$histfile" | LC_ALL=C awk '
  { sub(/^: [0-9]+:[0-9]+;/, "") }
  /\\$/ { cmd = cmd substr($0, 1, length($0) - 1) "↵"; next }
  { print cmd $0; cmd = "" }
' | tail -r | LC_ALL=C awk -v max="${1:-2000}" 'NF && !seen[$0]++ { print; if (++n == max) exit }'
