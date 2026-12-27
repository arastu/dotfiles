#!/bin/zsh
# Run the Kubernetes TUI in a kubectl context: `k9s.sh CONTEXT`, in a float
# opened by "Kubernetes". With --list, prints the contexts to choose from
# instead, each followed by "current" for the current one. Does not change
# the shell's current context.
source "$(dirname "$0")/lib.sh"

# The TUI to open: kdash or k9s (both take --context).
tui=kdash

if [[ ${1:-} == --list ]]; then
  current=$(kubectl config current-context 2>/dev/null || true)
  kubectl config get-contexts -o name 2>/dev/null |
    awk -v cur="$current" '{ print $0 "\t" ($0 == cur ? "current" : "") }'
  exit 0
fi

[[ -n ${1:-} ]] || exit 0
exec "$tui" --context "$1"
