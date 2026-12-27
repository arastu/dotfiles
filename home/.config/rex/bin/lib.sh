#!/bin/zsh
# Shared by the picker and prompt scripts in this directory (bin/). Sourced, not run.
set -eu

# FZF_DEFAULT_OPTS (Catppuccin colours) and PATH live in ~/.zsh/exports, and
# machine-specific exports such as KUBECONFIG in ~/.zsh/local; only interactive
# shells load them, so pull them in here.
[[ -r "$HOME/.zsh/exports" ]] && source "$HOME/.zsh/exports"
[[ -r "$HOME/.zsh/local" ]] && source "$HOME/.zsh/local"

# Where "Open Worktree" looks: must match worktree-path in ~/.config/worktrunk/config.toml.
WORKTREES=${REX_WORKTREES:-$HOME/.worktrees}

# Print the id of the session with this label, or nothing.
session_by_label() {
  rex ls --json | jq -r --arg label "$1" '[.sessions[] | select(.label == $label)][0].session_id // empty'
}

# Find or create a session labelled $1 with a shell in $2, and switch to it.
open_session() {
  local label=$1 dir=$2 session
  session=$(session_by_label "$label")
  if [[ -z $session ]]; then
    session=$(rex new "$label" -c "$dir" --json | jq -r '.session_id')
  fi
  select_session "$session" "$label"
}

# Where "Last Session" remembers switches: the current session on line 1, the
# one before it on line 2. core/util.lua reads and writes the same file.
HISTORY_FILE=$HOME/.local/state/rex/last-session

# Remember a switch from session $1 to session $2.
record_switch() {
  [[ -n $1 && $1 != $2 ]] || return 0
  mkdir -p "${HISTORY_FILE:h}"
  printf '%s\n%s\n' "$2" "$1" >"$HISTORY_FILE"
}

# Print the id of the Rex app attached to this float's session, or nothing.
app_client() {
  rex api call session.list_clients "{\"session_id\":\"$REX_SESSION\"}" |
    jq -r '[.clients[] | select(.info.kind == "app")][0].client_id // empty'
}

# Switch the Rex app this float was opened from to a session. Rex only allows
# this with Remote Control on (Settings > Rex Server), so fall back to a hint.
select_session() {
  local session=$1 label=$2 client
  record_switch "${REX_SESSION:-}" "$session"
  client=$(app_client)
  if [[ -n $client ]] && rex -C "$client" do session.select session_id="$session" >/dev/null 2>&1; then
    return 0
  fi
  printf '\nOpened session "%s". Press Cmd+K to switch to it.\n' "$label"
  printf 'Turn on Remote Control in Rex Settings > Rex Server to switch automatically.\n'
  pause
}

pause() {
  printf 'Press Return to close.'
  read -r _
}

# fzf with the floats' shared look (Catppuccin Macchiato): rounded frame
# titled $1, accent colour $2 for the prompt, pointer and search label, and a
# hint line $3 such as '↵ open   ⌃S split   ⎋ close'. The rest are fzf
# arguments, which can override any of these.
pick() {
  local label=$1 accent=$2 hints=$3
  shift 3
  fzf --ansi --layout reverse --style full --highlight-line --cycle \
    --border rounded --border-label " $label " --border-label-pos 3 \
    --input-label ' search ' --prompt '  ' --pointer '▌' --info inline-right \
    ${hints:+--header} ${hints:+" $hints"} ${hints:+--header-border} ${hints:+line} \
    --preview-label ' details ' --bind 'ctrl-/:toggle-preview' \
    --color "header:#6e738d,input-label:$accent,list-label:#8aadf4,preview-label:#a6da95" \
    --color 'border:#494d64,list-border:#494d64,input-border:#494d64,preview-border:#494d64' \
    --color "pointer:$accent,prompt:$accent,label:#cad3f5,info:#6e738d" \
    "$@"
}

# ANSI colours for picker rows: dim text and the accents.
DIM=$'\e[38;2;110;115;141m' GREEN=$'\e[38;2;166;218;149m' RESET=$'\e[0m'
