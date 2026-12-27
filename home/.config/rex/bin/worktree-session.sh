#!/bin/zsh
# Open the repo/branch session for a branch's worktree, creating the worktree
# with wt first: `worktree-session.sh BRANCH` for an existing branch, with
# --create for a new one. Run in a float by "New Worktree…" and "Switch
# Branch…" from the focused pane's directory, so wt's output shows while it
# works. The worktree lands where ~/.config/worktrunk/config.toml's
# worktree-path says (~/.worktrees/<repo>/<branch>).
source "$(dirname "$0")/lib.sh"

# `worktree-session.sh pr:N BRANCH` makes it from pull request N, whose
# branch is BRANCH ("Open Pull Request…").
target=${1:-}
[[ -n $target ]] || exit 0
branch=$target
create=()
if [[ $target == pr:* ]]; then
  branch=${2:-}
elif [[ ${2:-} == --create ]]; then
  create=(--create)
fi

git rev-parse --git-dir >/dev/null 2>&1 || { printf 'Not in a git repository. '; pause; exit 0; }

wt switch "${create[@]}" "$target" --no-cd || { pause; exit 1; }

# wt's {{ repo }}: the main checkout's directory name. The session is labelled
# repo/branch so the post-remove hook in the wt config can close it again.
repo=${$(git rev-parse --path-format=absolute --git-common-dir):h:t}
dir=$(git worktree list --porcelain |
  awk -v b="branch refs/heads/$branch" '/^worktree /{p=substr($0, 10)} $0 == b {print p}')
# wt names a pull request's branch differently when its name is taken.
[[ -n $dir ]] || { printf 'No worktree has the branch %s; see "wt list". ' "$branch"; pause; exit 1; }
open_session "$repo/$branch" "$dir"
