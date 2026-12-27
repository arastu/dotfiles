#!/usr/bin/env bash
#
# install.sh: set up a Mac from this repo.
#
#   1. Xcode Command Line Tools
#   2. Homebrew, then every package in home/.Brewfile
#   3. ~/.gitconfig.local (your git identity, kept out of the repo)
#   4. Symlink home/ into $HOME with GNU Stow, backing up what is in the way
#   5. zflash, the zsh plugin manager the shell config is written for
#
# Run it from a checkout, or straight from GitHub, in which case it first
# clones the repo to ~/.dotfiles (override with DOTFILES_DIR). The checkout
# can live anywhere; nothing depends on its location:
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/arastu/dotfiles/main/install.sh)"
#
# Safe to run again: every step checks before it acts. Nothing is deleted;
# files that would be replaced are moved to ~/.dotfiles-backup/<timestamp>/.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

REPO_URL="https://github.com/arastu/dotfiles.git"
# Empty when the script is piped or passed to `bash -c`, as the curl one-liner does.
SELF="${BASH_SOURCE[0]:-}"
if [[ -n "$SELF" && -f "$SELF" ]]; then
  DOTFILES="$(cd "$(dirname "$SELF")" && pwd -P)"
else
  DOTFILES=""
fi
PACKAGE="home"
SOURCE="$DOTFILES/$PACKAGE"
BREWFILE="$SOURCE/.Brewfile"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
ZFLASH_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zflash/zflash"
ZFLASH_REPO="https://github.com/arastu/zflash.git"

DRY_RUN=0
DO_BREW=1
DO_LINK=1
DO_EXTRAS=1
UNLINK=0

# ── output ───────────────────────────────────────────────────────────────

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  BOLD=$'\033[1m' DIM=$'\033[2m' RED=$'\033[31m' GREEN=$'\033[32m'
  YELLOW=$'\033[33m' BLUE=$'\033[34m' RESET=$'\033[0m'
else
  BOLD="" DIM="" RED="" GREEN="" YELLOW="" BLUE="" RESET=""
fi

step() { printf '\n%s==>%s %s%s%s\n' "$BLUE" "$RESET" "$BOLD" "$*" "$RESET"; }
info() { printf '    %s\n' "$*"; }
ok()   { printf '    %s✓%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '    %s!%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
die()  { printf '%serror:%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

# Run a command, or only print it under --dry-run.
run() {
  if (( DRY_RUN )); then
    printf '    %s[dry-run]%s %s\n' "$DIM" "$RESET" "$*"
  else
    "$@"
  fi
}

usage() {
  cat <<EOF
Usage: ./install.sh [options]

Sets up this Mac from the dotfiles in ${DOTFILES:-a fresh clone of $REPO_URL}.

Options:
  -n, --dry-run     Show what would be done, change nothing
      --no-brew     Skip Homebrew and the Brewfile
      --link-only   Only (re)create the symlinks in \$HOME
      --unlink      Remove the symlinks created by this script, then exit
  -h, --help        Show this help

Environment:
  NO_COLOR=1        Plain output
  DOTFILES_DIR      Where to clone the repo when run without a checkout
                    (default: ~/.dotfiles)
EOF
}

ORIGINAL_ARGS=("$@")

while (( $# )); do
  case "$1" in
    -n|--dry-run) DRY_RUN=1 ;;
    --no-brew)    DO_BREW=0 ;;
    --link-only)  DO_BREW=0; DO_EXTRAS=0 ;;
    --unlink)     UNLINK=1 ;;
    -h|--help)    usage; exit 0 ;;
    *)            usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

# ── steps ────────────────────────────────────────────────────────────────

preflight() {
  [[ "$(uname -s)" == "Darwin" ]] || die "this script is for macOS only"
  [[ "$(id -u)" -ne 0 ]] || die "do not run as root; sudo is asked for when needed"
}

# Not running from a checkout (the curl one-liner): get one, then hand over to
# the install.sh inside it with the same arguments.
bootstrap() {
  local dest="${DOTFILES_DIR:-$HOME/.dotfiles}"
  step "Fetching dotfiles into $dest"
  if ! xcode-select -p >/dev/null 2>&1; then
    # git comes with the Command Line Tools.
    install_xcode_clt
    (( DRY_RUN )) || exit 1
  fi
  if [[ -d "$dest/.git" && -x "$dest/install.sh" ]]; then
    ok "already cloned"
    run git -C "$dest" pull --ff-only --quiet || warn "could not update $dest; using it as it is"
  elif [[ -e "$dest" ]]; then
    die "$dest exists and is not a checkout of these dotfiles; move it or set DOTFILES_DIR"
  else
    run mkdir -p "$(dirname "$dest")"
    run git clone --quiet "$REPO_URL" "$dest"
  fi
  if (( DRY_RUN )) && [[ ! -x "$dest/install.sh" ]]; then
    info "[dry-run] would continue with $dest/install.sh"
    exit 0
  fi
  # Piped from curl, stdin is the script itself; give the prompts a terminal.
  # (Opening /dev/tty fails when there is no terminal at all, as in CI.)
  if [[ ! -t 0 ]] && (exec </dev/tty) 2>/dev/null; then
    exec "$dest/install.sh" ${ORIGINAL_ARGS[@]+"${ORIGINAL_ARGS[@]}"} </dev/tty
  fi
  exec "$dest/install.sh" ${ORIGINAL_ARGS[@]+"${ORIGINAL_ARGS[@]}"}
}

install_xcode_clt() {
  step "Xcode Command Line Tools"
  if xcode-select -p >/dev/null 2>&1; then
    ok "already installed"
    return
  fi
  if (( DRY_RUN )); then
    run xcode-select --install
    return
  fi
  xcode-select --install >/dev/null 2>&1 || true
  info "Finish the installer window that just opened, then run this script again."
  exit 1
}

# Put brew on PATH for this process (Apple silicon and Intel prefixes).
load_brew() {
  local prefix
  for prefix in /opt/homebrew /usr/local; do
    if [[ -x "$prefix/bin/brew" ]]; then
      eval "$("$prefix/bin/brew" shellenv)"
      return 0
    fi
  done
  return 1
}

install_homebrew() {
  step "Homebrew"
  if load_brew; then
    ok "already installed ($(brew --prefix))"
    return
  fi
  if (( DRY_RUN )); then
    info "[dry-run] would install Homebrew from https://brew.sh"
    return
  fi
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  load_brew || die "Homebrew installed but brew is not on PATH"
}

install_packages() {
  step "Packages (brew bundle)"
  if ! command -v brew >/dev/null 2>&1; then
    warn "brew not available, skipping"
    return
  fi
  # A single failing cask or App Store app should not stop the whole setup.
  if ! run brew bundle --file "$BREWFILE"; then
    warn "some packages failed to install; rerun: brew bundle --file $BREWFILE"
  fi
}

# Git identity lives in ~/.gitconfig.local so the tracked .gitconfig carries no
# name or email. Must run before linking: it reads the identity from whatever
# ~/.gitconfig is there now.
setup_git_identity() {
  step "Git identity (~/.gitconfig.local)"
  local file="$HOME/.gitconfig.local" name="" email=""
  if [[ -e "$file" ]]; then
    ok "already exists"
    return
  fi
  name="$(git config --global --get user.name 2>/dev/null || true)"
  email="$(git config --global --get user.email 2>/dev/null || true)"
  if [[ -z "$name" && -t 0 ]] && (( ! DRY_RUN )); then
    read -r -p "    Git user name: " name
  fi
  if [[ -z "$email" && -t 0 ]] && (( ! DRY_RUN )); then
    read -r -p "    Git email: " email
  fi
  if (( DRY_RUN )); then
    info "[dry-run] would write $file (name: ${name:-<ask>}, email: ${email:-<ask>})"
    return
  fi
  {
    echo "# Machine-specific git config, included last by ~/.gitconfig."
    echo "# Not tracked in the dotfiles repo."
    echo "[user]"
    if [[ -n "$name" ]]; then echo "	name = $name"; else echo "	# name = Your Name"; fi
    if [[ -n "$email" ]]; then echo "	email = $email"; else echo "	# email = you@example.com"; fi
  } >"$file"
  if [[ -n "$name" && -n "$email" ]]; then
    ok "written for $name <$email>"
  else
    warn "created without a full identity; edit $file"
  fi
}

# True when $1 is a symlink that resolves to something inside this repo.
links_into_repo() {
  local resolved
  resolved="$(cd "$(dirname "$1")" 2>/dev/null && cd "$(dirname "$(readlink "$1")")" 2>/dev/null && pwd -P)" || return 1
  [[ "$resolved/" == "$DOTFILES/"* ]]
}

FOREIGN_LINKS=()
CONFLICTS=()

# Walk home/ the way stow will, collecting what is in the way under $HOME.
#   symlink into this repo         → fine, stow owns it
#   symlink to somewhere else      → foreign; never touched, reported
#   real directory on both sides   → descend
#   anything else that exists      → conflict, moved to the backup dir
scan_conflicts() {
  local rel="$1" src entry name target
  src="$SOURCE${rel:+/$rel}"
  for entry in "$src"/* "$src"/.[!.]*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    name="$(basename "$entry")"
    target="$HOME/${rel:+$rel/}$name"
    if [[ -L "$target" ]]; then
      links_into_repo "$target" || FOREIGN_LINKS+=("$target -> $(readlink "$target")")
    elif [[ -d "$target" && -d "$entry" ]]; then
      scan_conflicts "${rel:+$rel/}$name"
    elif [[ -e "$target" ]]; then
      CONFLICTS+=("${rel:+$rel/}$name")
    fi
  done
}

link_dotfiles() {
  step "Symlinks ($SOURCE → $HOME)"
  if ! command -v stow >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      warn "stow is not installed yet (it is in the Brewfile); skipping the preview"
      return
    fi
    die "GNU Stow not found; install it with: brew install stow"
  fi

  # Keep ~/.config a real directory. Without it stow would link the whole
  # directory into the repo, and every app's state and tokens would land here.
  run mkdir -p "$HOME/.config"

  scan_conflicts ""

  if (( ${#FOREIGN_LINKS[@]} )); then
    warn "these paths are symlinks that point outside this repo:"
    local l
    for l in "${FOREIGN_LINKS[@]}"; do info "  $l"; done
    info "They probably belong to another dotfiles checkout. Remove them there"
    info "first (for a stow setup: 'stow -D .' in that checkout), then rerun."
    (( DRY_RUN )) || die "refusing to replace foreign symlinks"
    return
  fi

  if (( ${#CONFLICTS[@]} )); then
    info "moving existing files to $BACKUP_DIR"
    local c
    for c in "${CONFLICTS[@]}"; do
      run mkdir -p "$BACKUP_DIR/$(dirname "$c")"
      run mv "$HOME/$c" "$BACKUP_DIR/$c"
    done
  fi

  local flags=(--dir "$DOTFILES" --target "$HOME" --restow --verbose=1)
  if (( DRY_RUN )); then
    # The files above were not really moved, so a simulation would only
    # report them as conflicts.
    if (( ${#CONFLICTS[@]} )); then
      info "[dry-run] stow ${flags[*]} $PACKAGE"
      return
    fi
    flags+=(--simulate)
  fi
  stow "${flags[@]}" "$PACKAGE"
  ok "linked"
}

unlink_dotfiles() {
  step "Removing symlinks"
  command -v stow >/dev/null 2>&1 || die "GNU Stow not found"
  local flags=(--dir "$DOTFILES" --target "$HOME" --delete --verbose=1)
  (( DRY_RUN )) && flags+=(--simulate)
  stow "${flags[@]}" "$PACKAGE"
  ok "unlinked; backups, if any, are in ~/.dotfiles-backup"
}

install_zflash() {
  step "zflash (zsh plugin manager)"
  if [[ -f "$ZFLASH_DIR/zflash.zsh" ]]; then
    ok "already installed"
    return
  fi
  run git clone --quiet --depth=1 "$ZFLASH_REPO" "$ZFLASH_DIR"
  info "The first new shell clones the plugins and builds the init file."
}

# ~/.zsh/local is loaded last by the shell and ignored by git.
create_local_overrides() {
  step "Machine-local shell file (~/.zsh/local)"
  local file="$SOURCE/.zsh/local"
  if [[ -e "$file" ]]; then
    ok "already exists"
    return
  fi
  if (( DRY_RUN )); then
    info "[dry-run] would create $file"
    return
  fi
  cat >"$file" <<'EOF'
# Machine-specific aliases, functions and exports: work accounts, kubeconfigs,
# hosts, tokens. Loaded last by ~/.zsh/zflash.zsh. Ignored by git.
EOF
  ok "created"
}

summary() {
  step "Done"
  if (( DRY_RUN )); then
    info "Dry run: nothing was changed."
    return
  fi
  cat <<EOF
    Next:
      1. Open a new terminal (or run: exec zsh -l).
      2. Check ~/.gitconfig.local.
      3. Grant Accessibility / Input Monitoring to AeroSpace, skhd and
         Karabiner-Elements when macOS asks. See docs/keyboard.md.
      4. Sign in where needed: gh auth login, App Store for mas apps.
EOF
}

# ── main ─────────────────────────────────────────────────────────────────

preflight
[[ -n "$DOTFILES" && -d "$SOURCE" ]] || bootstrap

if (( UNLINK )); then
  unlink_dotfiles
  exit 0
fi

if (( DO_BREW )); then
  install_xcode_clt
  install_homebrew
  install_packages
else
  load_brew || true
fi

(( DO_EXTRAS )) && setup_git_identity
(( DO_LINK )) && link_dotfiles
if (( DO_EXTRAS )); then
  install_zflash
  create_local_overrides
fi
summary
