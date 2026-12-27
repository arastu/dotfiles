#!/bin/zsh
# Agent swarm: one worktree per branch (wt creates them under ~/.worktrees),
# each with a tab in this session running Claude Code with the same prompt.
# `swarm.sh "BRANCH…" [PROMPT]`, run in a float by "Agent Swarm…" from the
# focused pane's directory, inside a git repo.
source "$(dirname "$0")/lib.sh"

git rev-parse --git-dir >/dev/null 2>&1 || { printf 'Not in a git repository. '; pause; exit 0; }

branches=${1:-} prompt=${2:-}
[[ -n $branches ]] || exit 0

for branch in ${=branches}; do
  create=(--create)
  git show-ref --verify --quiet "refs/heads/$branch" && create=()
  # wt expands {{ worktree_path }}; the tab is labelled after the branch and
  # opened in the background so the swarm doesn't steal focus per agent.
  cmd=(window new -s "$REX_SESSION" "$branch" -c '{{ worktree_path }}' --focus=false --interactive -- claude)
  [[ -n $prompt ]] && cmd+=("$prompt")
  if ! wt switch "${create[@]}" "$branch" --no-cd -y -x rex -- "${cmd[@]}" >/dev/null; then
    printf 'Failed on %s. ' "$branch"; pause; exit 1
  fi
  printf '✓ %s\n' "$branch"
done
printf 'Started %d agent(s). ' "${#${=branches}}"
pause
