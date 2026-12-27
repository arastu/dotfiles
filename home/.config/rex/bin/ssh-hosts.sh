#!/bin/zsh
# Print the hosts in ~/.ssh/config (and the files it includes) for "SSH to
# Host…", one per line.
source "$(dirname "$0")/lib.sh"

# Host names from a config file and, recursively, its Include lines, leaving
# out patterns such as * and *.example.com.
hosts_in() {
  local file=$1 line word inc
  [[ -r $file ]] || return 0
  while read -r line; do
    case ${line:l} in
      host\ *)
        for word in ${=line#* }; do
          [[ $word == *[\*\?\!]* ]] || print -r -- "$word"
        done ;;
      include\ *)
        for inc in ${=line#* }; do
          inc=${inc/#\~/$HOME}
          [[ $inc == /* ]] || inc=$HOME/.ssh/$inc
          for f in ${~inc}(N); do hosts_in "$f"; done
        done ;;
    esac
  done <"$file"
}

hosts_in "$HOME/.ssh/config" | awk '!seen[$0]++'
