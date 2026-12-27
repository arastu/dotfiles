#!/bin/zsh
# Search the output of every terminal pane in every session with fzf, then go
# to the pane the picked line came from. Run by "Find Pane by Output…".
source "$(dirname "$0")/lib.sh"

# How much scrollback to search per pane, from the bottom.
LINES_PER_PANE=${REX_FIND_LINES:-2000}

# Rows: block id, session id, line number, where (session/window), the line.
rows=$(
  rex ls --json | jq -r '.sessions[] | [.session_id, .label] | @tsv' |
    while IFS=$'\t' read -r session label; do
      windows=$(rex window ls -s "$session" --json |
        jq -c '[.windows[] | {(.window_id): .label}] | add // {}')
      rex block ls -s "$session" --json | jq -r --argjson windows "$windows" --arg label "$label" '
        .blocks[] | select(.creator_name == "com.superlogical.terminal" and .placement == "placed") |
        [.block_id, $label + "/" + ($windows[.window_id] // "?")] | @tsv' |
        while IFS=$'\t' read -r block where; do
          [[ $block == ${REX_BLOCK:-} ]] && continue
          rex capture -s "$session" -b "$block" --trim --unwrap 2>/dev/null | tail -n "$LINES_PER_PANE" |
            LC_ALL=C awk -v b="$block" -v s="$session" -v w="$where" \
              'NF { printf "%s\t%s\t%d\t\033[38;2;198;160;246m%s\033[0m\t%s\n", b, s, NR, w, $0 }'
        done
    done
)
[[ -n $rows ]] || { printf 'No pane output to search. '; pause; exit 0; }

picked=$(pick "⌕  Find Pane by Output · ${#${(f)rows}} lines" '#c6a0f6' '↵ go to pane   ⎋ close' \
  --delimiter '\t' --with-nth 4,5 --tac --no-sort \
  --list-label ' output ' --preview-label ' pane ' --ghost 'text in any pane…' \
  --preview "rex capture -s {2} -b {1} --trim --unwrap | tail -n $LINES_PER_PANE |
    LC_ALL=C awk -v n={3} 'NR == n { printf \"\\033[7m%s\\033[0m\\n\", \$0; next } { print }'" \
  --preview-window 'right,55%,wrap,+{3}-/2' <<<"$rows") || exit 0

IFS=$'\t' read -r block session _ where _ <<<"$picked"
rex focus -s "$session" "$block" >/dev/null
[[ $session == ${REX_SESSION:-} ]] || select_session "$session" "${where%%/*}"
