#!/bin/zsh
# The finish-notification watcher behind "Finish Notifications" (see
# notify.lua for what it notifies about):
#   notify.sh start    start it unless it is running
#   notify.sh stop     stop it
#   notify.sh status   print "on" or "off"
#   notify.sh resume   start it if it was on when Rex last ran (init.lua)
# It runs detached from any pane and writes to ~/.local/state/rex/notify.log.
source "$(dirname "$0")/lib.sh"

script=${0:A:h}/notify.lua
state=$HOME/.local/state/rex
flag=$state/notify-on
log=$state/notify.log

watcher() { pgrep -f "rex do $script" }

# Starts the watcher unless one is running. The lock keeps two starts at the
# same moment (a config check beside a reload) from both starting one.
start() {
  mkdir -p "$state"
  zmodload zsh/system
  : >>"$state/notify.lock"
  zsystem flock -t 10 "$state/notify.lock" || return 0
  watcher >/dev/null && return 0
  # A fresh log each start keeps it small.
  nohup rex do "$script" --all >"$log" 2>&1 </dev/null &!
  sleep 0.5
}

case ${1:-status} in
  start)  start; : >"$flag" ;;
  stop)   rm -f "$flag"; pkill -f "rex do $script" || true ;;
  resume) [[ -e $flag ]] || exit 0; sleep ${2:-0}; start ;;
  status) watcher >/dev/null && print on || print off ;;
  *)      print -u2 "usage: notify.sh start|stop|status|resume"; exit 2 ;;
esac
