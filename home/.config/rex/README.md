# Rex

Configuration for [Rex](https://www.superlogical.com/rex), read from `~/.config/rex/init.lua`.
Reload with `rex config reload`, validate with `rex config check`, and see the merged
key bindings with `rex keymap`.

| Path | What it holds |
| --- | --- |
| `init.lua` | Entry point: requires each module in `actions/`, then `keymaps`. |
| `core/util.lua` | Shared helpers: paths, the focused pane's directory, shells, splits, session switching, `pick`/`input` for palette prompts, and `float{}` for floating-pane actions. |
| `core/layout.lua` | Reads project layout files and turns them into Rex windows. |
| `actions/*.lua` | Custom actions, one file per area: `floats`, `pickers`, `sessions`, `projects`, `worktrees`, `claude`, `open`, `keymaps`. Each action is in the command palette and runnable with `rex do NAME`. |
| `keymaps.lua` | Key bindings and the resize key mode. |
| `layouts/*.json` | Window layouts per project, by session label. `example.json` shows the format. |
| `bin/lib.sh`, `bin/*.sh` | Scripts behind the actions (zsh, jq): the lists the palette pickers show, the wt work that runs in a float, and the one fzf picker left, Find Pane by Output. |
| `plugins/` | Rex plugins. |

To add an action, put it in the matching `actions/` file (or a new one required from
`init.lua`), bind it in `keymaps.lua`, and run `rex config check`.

Rex's own defaults stay in place: Cmd+D split, Cmd+K sessions, Cmd+P go to anything,
Cmd+T tab, Cmd+W close, Shift+Cmd+Enter zoom, Alt+Cmd+Arrows focus panes.
Everything below starts with Shift+Alt so it never clashes with them.

## Keymaps

### Floating tools and pickers

Floats open in the focused pane's directory and close when the program exits. The first six keys
below toggle: pressed in the float they hide it with its program still running, and pressed again
they bring it back. A float belongs to the directory it was opened for, so the key pressed from a
pane in another directory replaces it; the scratch terminal and lazydocker are kept instead. Pickers and
prompts are asked in the command palette ([custom UI](https://www.superlogical.com/rex/docs/customize/custom-ui),
`rex.ui.pick` and `rex.ui.input`), which needs Rex's control API revision 17 or later. Where a
pick can be used several ways, a second pick asks which, the default first; bind the action
with its `open` argument to skip it: `rex.bind(key, "ssh_host", { open = "split" })`.

| Key | Action | Notes |
| --- | --- | --- |
| Shift+Alt+J | Scratch terminal | A shell in a near-full-window float. |
| Shift+Alt+G | Lazygit | |
| Shift+Alt+U | Neovim here | `nvim .` on the directory. |
| Shift+Alt+Y | Yazi | File manager. |
| Shift+Alt+F | File browser | Rex's own file browser block, on the directory. |
| Shift+Alt+Enter | Open selected file | What the file browser has selected, in Neovim (a float), Quick Look, Zed or Finder. `{ with = "nvim" }` skips the pick. |
| Shift+Alt+V | Quick Look | Rex's read-only viewer in a float: text, hex, or the contents of a folder or archive. Shows the file browser's selection, or asks for one of the directory's files. |
| Shift+Alt+T | Run task | `package.json` scripts, Makefile targets and just recipes of the directory and its repository; then run it here, in a split or in a tab. |
| Shift+Alt+Cmd+L | Lazydocker | |
| Shift+Alt+Cmd+K | Kubernetes | Pick a kubectl context, then kdash (or k9s, set in `bin/k9s.sh`) opens in a float. |
| Cmd+/ | Show keymaps | The config's bindings with action titles. Enter runs the chosen one. |
| Shift+Alt+Cmd+R | Command history | The newest 2,000 distinct commands in zsh history. Enter types the command at the pane's prompt. |
| Shift+Alt+Cmd+X | Kill port | Tick processes listening on TCP ports, then choose Terminate or Force Kill. |
| Shift+Alt+Cmd+H | SSH to host | Hosts in `~/.ssh/config` and its includes; then tab, split or session. |
| Shift+Alt+Cmd+P | Forward port | Pick a host, type `8080` or `3000:8080` (local:remote); `ssh -N -L` runs in a tab, and closing the tab ends the forward. |
| Shift+Alt+Cmd+N | Finish notifications | Turns the watcher on or off. See below. |
| Shift+Alt+Z | Jump to directory | zoxide's directories; then cd the focused pane, or open a split, tab or session. |

Finish notifications come from `bin/notify.lua`, a `rex do --all` script that runs apart from any
pane and starts again with Rex while it is on. It shows a desktop notification when a command that
ran for 30 seconds or longer (`REX_NOTIFY_SECONDS`) returns to the prompt, and when Claude Code
stops working, unless you are looking at that pane. Clicking one brings Rex forward and focuses the
pane. It logs to `~/.local/state/rex/notify.log`.

### Sessions

| Key | Action | Notes |
| --- | --- | --- |
| Shift+Alt+S | Switch session | Pick a session; the current one is marked. |
| Shift+Alt+; | Last session | Back to the session you were in before, like tmux's `switch-client -l`. |
| Shift+Alt+Cmd+G | Find pane by output | fzf in a float, with a preview of the pane. Searches the last 2000 lines of every pane in every session (`REX_FIND_LINES` changes it). Enter goes to the pane. |

Switches made by these actions and the pickers are remembered in `~/.local/state/rex/last-session`.
A switch made with Cmd+K isn't seen, but Last Session still takes you back from it.

Palette only: Kill Sessions (tick several).

### Projects

Project sessions are labelled after the directory. A layout in `<repo>/.rex.json`, or
`layouts/<label>.json` to keep it out of the repo, describes the windows to open.

| Key | Action | Notes |
| --- | --- | --- |
| Shift+Alt+O | Open project | Pick from `~/Workspace/*` and `~/.dotfiles`; switches to the session, creating it with its layout if needed. |
| Shift+Alt+L | Open project layout | Opens the focused repository's layout windows in the current session, or a file browser, Neovim and a shell side by side when it has no layout file. |

Palette only: Open Workspace Project (`rex do workspace name=NAME`), Open Dotfiles Session,
Open Project Session (`rex do project dir=DIR`).

### Worktrees

Managed by [wt](https://worktrunk.dev) under `~/.worktrees/<repo>/<branch>`, with sessions
labelled `repo/branch`. See `~/.config/worktrunk/config.toml` for the hooks.

| Key | Action | Notes |
| --- | --- | --- |
| Shift+Alt+B | New worktree | Asks for a branch; wt creates the worktree in a float and its session opens. |
| Shift+Alt+Cmd+O | Open worktree | Pick from every worktree. |
| Shift+Alt+Cmd+B | Remove worktree | Pick one of this repository's worktrees; wt removes it in a float and also closes the session. |
| Shift+Alt+P | Open pull request | This repository's open pull requests, from `gh`; wt checks the chosen one out as a worktree (forks too) and its session opens. |
| Ctrl+Shift+Alt+B | Switch branch | This repository's branches, local and remote, newest first; then Switch Here (or its session when another worktree has it) or Open as Worktree Session. |

### Claude Code

| Key | Action | Notes |
| --- | --- | --- |
| Shift+Alt+Cmd+C | Claude in split | Starts `claude` to the right of the focused pane. `rex do claude_split prompt="…"` starts it with a prompt. |
| Shift+Alt+Cmd+A | Claude with prompt | Asks for a prompt first. |
| Shift+Alt+Cmd+F | Fork Claude session | Resumes a fork of the focused pane's Claude session in a split. |
| Shift+Alt+Cmd+S | Agent swarm | Asks for branch names and one prompt; a worktree and a tab running `claude` per branch, made in a float. |

### Open elsewhere

| Key | Action |
| --- | --- |
| Shift+Alt+E | Open directory in Finder |
| Shift+Alt+Cmd+E | Open directory in Zed |
| Shift+Alt+I | Rename pane |

Palette only: Open Repository on GitHub.

### Resize mode

Shift+Alt+R enters the mode. It is exclusive, so other keys do nothing until you leave.

| Key | Action |
| --- | --- |
| Arrows | Resize the focused pane |
| Shift+Arrows | Resize by 15 |
| = | Balance splits |
| Enter or Escape | Leave the mode |

## Session switching

Actions run from a key or the palette switch the app to a session themselves. The floats
that end by switching (New Worktree, a new worktree from Switch Branch, Find Pane by Output)
ask the app from outside, which needs Remote Control (Settings > Rex Server). While it is off
they print the session name and you press Cmd+K.
