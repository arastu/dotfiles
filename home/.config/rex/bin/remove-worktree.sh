#!/bin/zsh
# Remove one of this repository's worktrees with wt, which also deletes a
# merged branch and, via its post-remove hook, closes the Rex session:
# `remove-worktree.sh BRANCH`, run in a float by "Remove Worktree…" from the
# focused pane's directory. With --list, prints the worktrees to choose from
# instead: branch, wt's status symbols, path.
source "$(dirname "$0")/lib.sh"

worktrees=$(wt list --format json 2>/dev/null) || { print -u2 'Not in a git repository.'; exit 1; }

if [[ ${1:-} == --list ]]; then
  jq -r '.items[] | select(.worktree != null and (.worktree.main | not)) |
    [.branch, .display.symbols, .worktree.path] | @tsv' <<<"$worktrees"
  exit
fi

branch=${1:-}
[[ -n $branch ]] || exit 0

# Run wt from the main checkout, so removing the worktree this pane is in works too.
main=$(jq -r '.items[] | select(.worktree.main) | .worktree.path' <<<"$worktrees")

# wt keeps unmerged branches, and refuses worktrees with uncommitted changes.
if ! wt -C "$main" remove --foreground "$branch"; then
  printf '\nRemove anyway, discarding uncommitted changes? [y/N] '
  read -r answer
  [[ $answer == [yY] ]] || exit 0
  wt -C "$main" remove --foreground --force "$branch"
fi
