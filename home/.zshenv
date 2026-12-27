# Read by every zsh, scripts included, so it stays at one line.
# Skip the system-wide /etc/zprofile and /etc/zshrc: each forks a process
# (path_helper, locale) for ~3 ms per shell. What they set up lives in
# ~/.zsh/exports (PATH) and ~/.zsh/options (COMBINING_CHARS, bindkey -e).
setopt no_global_rcs
[[ -r "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

