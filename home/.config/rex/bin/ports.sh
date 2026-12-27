#!/bin/zsh
# Print the processes listening on TCP ports for "Kill Port…": port, command,
# pid, address.
source "$(dirname "$0")/lib.sh"

lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR > 1 {
  addr = $9; port = addr; sub(/.*:/, "", port)
  key = port "/" $2
  if (seen[key]++) next
  printf "%s\t%s\t%s\t%s\n", port, $1, $2, addr
}' | sort -n
