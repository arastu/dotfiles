#!/bin/zsh
# Print the branches of the repository in the current directory, newest commit
# first, for "Switch Branch…": branch, mark (here, worktree, remote or empty),
# relative date, subject, and the path of the worktree that has it checked
# out. Remote branches without a local one are listed under their local name;
# those that have one are left out.
source "$(dirname "$0")/lib.sh"

git rev-parse --git-dir >/dev/null 2>&1 || { print -u2 'Not in a git repository.'; exit 1; }

current=$(git branch --show-current)

# Branch -> path of the worktree that has it checked out.
typeset -A worktree
while read -r key value; do
  case $key in
    worktree) dir=$value ;;
    branch) worktree[${value#refs/heads/}]=$dir ;;
  esac
done < <(git worktree list --porcelain)

typeset -A seen
git for-each-ref --sort=-committerdate \
  --format='%(refname)%09%(refname:short)%09%(committerdate:relative)%09%(subject)' \
  refs/heads refs/remotes |
while IFS=$'\t' read -r ref name date subject; do
  case $ref in
    refs/remotes/*/HEAD) continue ;;
    refs/remotes/*)
      name=${name#*/}
      (( ${+seen[$name]} )) && continue
      mark=remote
      ;;
    *)
      if [[ $name == $current ]]; then mark=here
      elif (( ${+worktree[$name]} )); then mark=worktree
      else mark=''
      fi
      ;;
  esac
  seen[$name]=1
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$mark" "$date" "$subject" "${worktree[$name]:-}"
done
