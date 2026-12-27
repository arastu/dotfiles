# dotfiles

[![CI](https://github.com/arastu/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/arastu/dotfiles/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

My macOS setup: Rex, zsh assembled by
[zflash](https://github.com/arastu/zflash) in about 9 ms, Starship, fzf,
Neovim, and a Barrly + AeroSpace desktop. One script installs it, GNU Stow
symlinks it, and everything draws from one palette, Catppuccin Macchiato.

![Rex with Neovim, lazygit and a shell in split panes](docs/screenshots/01-rex.png)

## Contents

- [Install](#install)
- [What the installer does](#what-the-installer-does)
- [Layout](#layout)
- [Machine-local files](#machine-local-files)
- [Daily flow](#daily-flow)
- [Terminal](#terminal)
- [Shell](#shell)
- [Theme](#theme)
- [Bar](#bar)
- [Keyboard](#keyboard)
- [Editors, files, git](#editors-files-git)
- [Maintenance](#maintenance)
- [Uninstall](#uninstall)
- [License](#license)

## Install

Requirements: macOS on Apple silicon or Intel, and an admin account. Everything
else (Xcode Command Line Tools, Homebrew, Stow) is installed for you.

One line, on a fresh Mac. It clones the repo to `~/.dotfiles` and runs the
installer from there:

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/arastu/dotfiles/main/install.sh)"
```

Or clone it yourself, which lets you read the script and preview it first:

```sh
git clone https://github.com/arastu/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh --dry-run   # see what would happen
./install.sh
```

To pass options to the one-liner, add them after a name for the script, for
example `bash -c "$(curl -fsSL …/install.sh)" install.sh --no-brew`. Set
`DOTFILES_DIR` to clone somewhere other than `~/.dotfiles`.

The checkout can live anywhere: clone it wherever you like, or set
`DOTFILES_DIR` for the one-liner. Nothing hard-codes the path. The shell
exports it as `$DOTFILES`, and the `dotlink` alias and the Rex `dotfiles`
action find the repo by resolving their own symlinks.

| Option | Does |
| --- | --- |
| `-n`, `--dry-run` | Prints every step, changes nothing |
| `--no-brew` | Skips Homebrew and the Brewfile |
| `--link-only` | Only (re)creates the symlinks |
| `--unlink` | Removes the symlinks and exits |
| `-h`, `--help` | Usage |

The same steps are available as `make` targets; run `make` to list them.

> [!NOTE]
> The Brewfile is my full package list, about 230 entries including casks
> and App Store apps. If you are not me, read `home/.Brewfile` first, or run
> `./install.sh --no-brew` and install only what you want.

After the first run:

1. Open a new terminal. The first shell clones the zsh plugins and builds the init file.
2. Check `~/.gitconfig.local`.
3. Grant Accessibility and Input Monitoring to AeroSpace, skhd and Karabiner-Elements when macOS asks. See [docs/keyboard.md](docs/keyboard.md).
4. Sign in where needed: `gh auth login`, and the App Store for `mas` apps.

## What the installer does

`install.sh` is safe to run again; each step checks before it acts. Started
from the one-liner, it first clones this repo (or updates an existing clone)
and continues from the copy on disk.

1. Installs the Xcode Command Line Tools if they are missing.
2. Installs Homebrew if it is missing, then runs `brew bundle` on `home/.Brewfile`. A failing package is reported and does not stop the run.
3. Writes `~/.gitconfig.local` with your git name and email, taken from your current git config or asked for.
4. Symlinks `home/` into `$HOME` with `stow`. Files already in the way are moved to `~/.dotfiles-backup/<timestamp>/`, never deleted. Symlinks that point to another dotfiles checkout are reported and left alone.
5. Clones zflash into `~/.local/share/zflash/zflash`.
6. Creates an empty `~/.zsh/local` for machine-specific shell config.

`~/.config` is kept as a real directory and each app's folder is linked into
it, so apps that are not in this repo never write their state or tokens here.

## Layout

```text
.
├── install.sh          # the installer
├── Makefile            # install, link, unlink, brew, brew-dump, lint
├── home/               # mirrors $HOME; everything in here gets symlinked
│   ├── .zshrc  .zshenv  .zsh/
│   ├── .gitconfig  .Brewfile
│   └── .config/
├── docs/               # keyboard guide and screenshots
└── .github/workflows/  # shellcheck, zsh syntax check, installer dry run
```

| Path under `home/` | What |
| --- | --- |
| `.zshrc`, `.zshenv`, `.zsh/` | Shell. `.zsh/zflash.zsh` is the ordered spec of everything the shell loads; `options`, `exports`, `aliases`, `functions`, `zstyles`, `mise` are the pieces |
| `.gitconfig`, `.config/git/ignore` | Git aliases and settings, global gitignore. No identity in here, see [Machine-local files](#machine-local-files) |
| `.Brewfile` | Every brew formula, cask, App Store app and editor extension. Also works as `brew bundle --global` |
| `.config/rex/` | Terminal: [Rex](https://www.superlogical.com/rex), configured in Lua (`init.lua`, `actions/`, `keymaps.lua`). See [Terminal](#terminal) |
| `.config/starship.toml`, `.config/nvim/`, `.config/zellij/`, `.config/zed/` | Prompt, LazyVim, multiplexer, Zed |
| `.config/aerospace/`, `.config/borders/` | Tiling window manager (window rules, gaps, monitor pinning; no key bindings of its own), focused-window ring |
| `.config/karabiner/`, `.config/skhd/` | Keyboard: Caps Lock → language switch/Hyper and a Space nav layer (Karabiner-Elements), every Hyper shortcut (skhd). See [docs/keyboard.md](docs/keyboard.md) |
| `.config/mise/config.toml` | Dev tools and per-project env (replaces direnv) |
| `.config/sketchybar/` | Previous top bar, config kept. The bar is now [Barrly](https://github.com/arastu/barrly), which keeps its settings in macOS defaults, not in this repo |
| `.config/btop/`, `htop/`, `eza/`, `fastfetch/`, `gh/`, `tinycast/`, `worktrunk/`, `mddog/`, `thefuck/`, `posting/`, `skillshare/` | Small per-tool configs |

## Machine-local files

Anything personal or specific to one machine stays out of git. These files are
read when present and are never committed:

| File | For |
| --- | --- |
| `~/.gitconfig.local` | Git name, email, signing key, `includeIf` rules for work repos. Included last by `.gitconfig` |
| `~/.zsh/local` | Aliases, functions and exports for one machine: work accounts, kubeconfigs, hosts, tokens. Loaded last by the shell |

Credentials that apps write next to their config, such as `gh/hosts.yml`, are
listed in `.gitignore`. `make lint` runs [gitleaks](https://github.com/gitleaks/gitleaks)
over the tree; run it before pushing.

## Daily flow

1. Open Rex. The shell is up in about 9 ms with Starship, autosuggestions, syntax highlighting and fzf-tab.
2. Jump to a project: `cd <word>` or `z <word>` jumps by frecency, `zi` picks interactively, `w` goes to `~/Workspace`.
3. `Ctrl-T` (fzf) picks files inline, `Alt-C` jumps into a directory, and `Shift+Alt+Z` in Rex jumps to any zoxide directory.
4. Windows are tiled by AeroSpace and driven from Hyper (Caps Lock) shortcuts in skhd. See [docs/keyboard.md](docs/keyboard.md).

## Terminal

[Rex](https://www.superlogical.com/rex) is the terminal and the multiplexer:
sessions, tabs and split panes live in its server, so there is no tmux or
Zellij layer on top. The config is Lua in `home/.config/rex/`: `init.lua` loads
one file of custom actions per area from `actions/`, and `keymaps.lua` binds
them. Every action is also in the command palette and runnable from a script
with `rex do NAME`.

Rex's defaults stay as they are (`Cmd+D` split, `Cmd+T` tab, `Cmd+K` sessions,
`Cmd+P` go to anything). Everything added here starts with `Shift+Alt`:

| Key | Does |
| --- | --- |
| `Shift+Alt+O` | Open a project from `~/Workspace` as its own session, with its saved layout |
| `Shift+Alt+L` | Open the focused repository's layout: file browser, Neovim and a shell side by side |
| `Shift+Alt+S` / `Shift+Alt+;` | Switch session / back to the last one |
| `Shift+Alt+J` `G` `U` `Y` | Floating scratch terminal, lazygit, Neovim, Yazi, in the focused pane's directory |
| `Shift+Alt+Z` | Jump to a zoxide directory: cd here, or open it in a split, tab or session |
| `Shift+Alt+T` | Run a `package.json` script, Makefile target or just recipe |
| `Shift+Alt+B` / `Shift+Alt+P` | New git worktree with its own session / check out a pull request as one |
| `Shift+Alt+Cmd+C` | Claude Code in a split next to the focused pane |
| `Shift+Alt+R` | Resize mode: arrows resize, `=` balances |
| `Cmd+Alt+/` | Show every binding in this config |

The full list, the per-project layout files and the notification watcher are
in [home/.config/rex/README.md](home/.config/rex/README.md). After editing the
config, run `rex config check`, then `rex config reload`.

## Shell

![zsh prompt with Starship and eza in Rex](docs/screenshots/02-prompt.png)

| Key or command | Does |
| --- | --- |
| `Ctrl-T` / `Alt-C` | fzf file picker / cd into a directory |
| `Ctrl-R` | Multi-word history search |
| `Tab` | fzf-tab completion with eza or bat preview |
| `cd <word>` / `zi` | zoxide jump / pick |
| `..` `...` / `w` `dl` `dt` | Up / Workspace, Downloads, Desktop |
| `ls` `lt` `lsa` `lta` | eza, tree, with dotfiles |
| `cat` | glow for markdown, bat for everything else |
| `n` | Neovim on the cwd |
| `g` `gcm` `gcam` `gcad` | git, commit, commit all, amend all |
| `upgrade` | brew upgrade, zflash update, cleanup, reload |

### mise

mise replaces direnv. Any directory with a `uv.lock` activates its `.venv` on entry (`python.uv_venv_auto`). Other projects declare tools and env in `mise.toml`:

```toml
[tools]
node = "22"

[env]
APP_ENV = "dev"
_.file = ".env"
```

## Theme

One palette, [Catppuccin Macchiato](https://github.com/catppuccin/catppuccin), copied into each tool that cannot read it from the terminal:

| Tool | Where |
| --- | --- |
| Starship | `[palettes.catppuccin_macchiato]` in `starship.toml`; directory + git on the left, everything else on the right |
| fzf, fzf-tab | `FZF_DEFAULT_OPTS` in `home/.zsh/exports`, transparent background |
| SketchyBar | `home/.config/sketchybar/colors.sh` |
| JankyBorders | mauve ring in `bordersrc` |
| Neovim | `lua/plugins/colorscheme.lua` (LazyVim bundles catppuccin) |
| Zellij | `theme "catppuccin-macchiato"` (built in) |
| bat | `BAT_THEME=ansi`, follows the terminal |

## Bar

[Barrly](https://github.com/arastu/barrly) draws one 38 px strip that floats 6 px below the top edge (the macOS menu bar is set to auto-hide). AeroSpace reserves the room with `gaps.outer.top`: 50 on an external display, 12 on the notched built-in one, where macOS keeps the menu-bar strip reserved anyway. AeroSpace's `after-startup-command` launches Barrly together with JankyBorders rather than as brew services, so the bar comes up after the window manager; it reads workspaces and focus changes over the AeroSpace socket, so `aerospace.toml` needs no callbacks for it. Widgets are set up in Barrly's own settings window (`barrly settings`).

The SketchyBar setup this replaced is still in `home/.config/sketchybar/`.

| Key (skhd) | Does |
| --- | --- |
| `hyper-r` | Refresh every Barrly widget |
| `hyper-z` | Zen mode: only workspaces, front app, clock and battery |

## Keyboard

Caps Lock held is Hyper (ctrl+alt+cmd+shift), tapped switches language; Space held turns `hjkl` into arrows. That is Karabiner-Elements. Every system shortcut sits on Hyper in skhd and drives AeroSpace through its CLI, so alt, cmd and ctrl reach the apps untouched. Full key map, install steps and the gotchas in [docs/keyboard.md](docs/keyboard.md).

## Editors, files, git

| Tool | Open with |
| --- | --- |
| Neovim (LazyVim) | `n`, `vim <file>` |
| Yazi | `yazi` |
| Superfile | `spf` |
| lazygit | `lazygit` |
| lazydocker | `lazydocker` |
| bat, glow, delta, tldr, btop, dust, duf, hyperfine | as named |

![Yazi](docs/screenshots/03-yazi.png)

![lazygit](docs/screenshots/04-lazygit.png)

## Maintenance

| When | Run |
| --- | --- |
| Changed `.zsh/*` or the zflash spec | `zflash build`, then `reload` |
| Added a file or directory under `home/` | `make link` (or `dotlink`) |
| Installed or removed a brew package | `make brew-dump`, review the diff, commit |
| Before committing | `make lint` (shellcheck, zsh syntax, gitleaks) |
| Weekly update | `upgrade` |
| Changed `aerospace.toml` | Nothing, it reloads on save (`auto-reload-config`) |
| Docked or undocked and windows keep the old screen's size | Quit and reopen AeroSpace (0.22 keeps stale monitor info when the only display is swapped) |
| Bar shows stale data | `hyper-r` |
| Slow shell start | `zflash bench 10`, `zflash list` |
| Snapshot before an experiment | `tar -czf ~/Backups/dotfiles-$(date +%F).tar.gz -C ${DOTFILES:h} ${DOTFILES:t} && brew bundle dump --force --file ~/Backups/Brewfile-$(date +%F)` |

The screenshots in `docs/screenshots` are captures of the Rex window, taken with `screencapture -l <window id>` in a tab opened on this repo.

## Uninstall

```sh
"$DOTFILES/install.sh" --unlink
```

This removes the symlinks only. Homebrew packages stay installed, and whatever
the installer moved aside is still in `~/.dotfiles-backup/`.

## License

[MIT](LICENSE). The Neovim config is based on the
[LazyVim starter](https://github.com/LazyVim/starter), which is Apache-2.0
(see `home/.config/nvim/LICENSE`).
