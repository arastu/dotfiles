#!/bin/zsh
# Print the tasks of the current directory, and of its repository when that is
# another directory, for "Run Task…": the command to run, the file it comes
# from, what it does, and the directory to run it in.
source "$(dirname "$0")/lib.sh"

tasks_in() {
  local dir=$1 pm f name
  if [[ -r $dir/package.json ]]; then
    pm=npm
    [[ -e $dir/pnpm-lock.yaml ]] && pm=pnpm
    [[ -e $dir/yarn.lock ]] && pm=yarn
    [[ -e $dir/bun.lock || -e $dir/bun.lockb ]] && pm=bun
    jq -r --arg pm "$pm" --arg dir "$dir" '(.scripts // {}) | to_entries[] |
      "\($pm) run \(.key)\tpackage.json\t\(.value | gsub("[\t\n]"; " "))\t\($dir)"' \
      "$dir/package.json" 2>/dev/null || true
  fi
  for f in Makefile makefile GNUmakefile; do
    [[ -r $dir/$f ]] || continue
    # Targets, with the text after "##" on their line as what they do.
    awk -v dir="$dir" -v file="$f" '/^[A-Za-z0-9][A-Za-z0-9_.\/-]*:([^=]|$)/ {
      name = $0; sub(/:.*/, "", name)
      if (seen[name]++) next
      help = ""
      if (match($0, /## .*/)) help = substr($0, RSTART + 3)
      printf "make %s\t%s\t%s\t%s\n", name, file, help, dir
    }' "$dir/$f"
    break
  done
  for f in justfile Justfile .justfile; do
    [[ -r $dir/$f ]] && (( $+commands[just] )) || continue
    for name in ${=$(just --justfile "$dir/$f" --summary 2>/dev/null)}; do
      printf 'just %s\t%s\t\t%s\n' "$name" "$f" "$dir"
    done
    break
  done
}

here=$PWD
tasks_in "$here"
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=
[[ -n $root && $root != $here ]] && tasks_in "$root"
exit 0
