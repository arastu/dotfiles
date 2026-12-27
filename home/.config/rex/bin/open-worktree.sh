#!/bin/zsh
# Print every worktree under ~/.worktrees for "Open Worktree…": its repo/branch
# session label, its directory, and the relative date of its last commit.
source "$(dirname "$0")/lib.sh"

# Worktrees live at ~/.worktrees/<repo>/<sanitized branch> (wt's worktree-path),
# so read the real branch from git for the repo/branch label that
# "New Worktree" and wt's post-remove hook use.
for dir in "$WORKTREES"/*/*(N/); do
  branch=$(git -C "$dir" branch --show-current 2>/dev/null) || continue
  printf '%s/%s\t%s\t%s\n' "${dir:h:t}" "${branch:-${dir:t}}" "$dir" \
    "$(git -C "$dir" log -1 --format='%cr' 2>/dev/null)"
done | sort -f
