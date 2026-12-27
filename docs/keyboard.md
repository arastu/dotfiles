# Keyboard: Karabiner-Elements + skhd + AeroSpace

Every system-wide shortcut on this machine goes through three layers, each with one job:

```
physical keys
   │
   ▼
Karabiner-Elements      rewrites keys: Caps Lock → language switch / Hyper, Space held →
   │                     nav layer. Everything else passes through.
   ▼
skhd     (user agent)   binds Hyper+key to shell commands, almost all `aerospace …`.
   │
   ▼
AeroSpace               tiles windows. Has no key bindings of its own any more.
```

| Path | What |
| --- | --- |
| `.config/karabiner/karabiner.json` | The remap. Two rules, documented below. Karabiner's native config path, read live |
| `.config/skhd/skhdrc` | Every shortcut. Sections: launchers, window management, workspaces, utilities |
| `.config/aerospace/aerospace.toml` | Window rules, gaps, monitor pinning. `mode.main.binding` is intentionally empty |

## Why three tools

- **Karabiner-Elements** works below macOS, on the raw HID events, so it can turn one physical key into something else based on tap vs hold, and can define layers. It cannot see which app is focused and should not launch things.
- **skhd** is a hotkey daemon. It sees key events with their modifiers and runs a shell command. It is the only place a shortcut is bound, so there is exactly one file to read when a key does something unexpected.
- **AeroSpace** could bind keys itself, but then two programs would be fighting over the same key space. All its bindings were removed; skhd calls its CLI instead.

The glue between the first two is the **Hyper** modifier: ctrl+alt+cmd+shift pressed together. No application or macOS shortcut uses that combination, so anything bound to it can never collide with an editor or the terminal. Nobody presses four keys, though. Karabiner makes *holding Caps Lock* emit all four, so Hyper is simply "Caps Lock held", and alt, cmd and ctrl are left entirely to the apps.

## Karabiner-Elements

### What it does

| Key | Tap | Hold |
| --- | --- | --- |
| Caps Lock | toggle input source U.S. ↔ Persian | Hyper (ctrl+alt+cmd+shift) |
| Space | Space | `nav` layer, see below |
| fn | passes through (Globe shortcuts, fn+arrows still work) | F row becomes plain F1 … F12 |
| F row | what the keycaps show: 🔅 🔆 Mission Control, Spotlight, Dictation, Focus, ◀◀ ▶⏸ ▶▶ 🔇 🔉 🔊 | |

`nav` layer, while Space is held:

| Keys | Sends | Meaning |
| --- | --- | --- |
| `h` `j` `k` `l` | ← ↓ ↑ → | arrows |
| `u` / `i` | Page Down / Page Up | like vim `C-d` / `C-u` |
| `y` / `o` | ⌘← / ⌘→ | line start / line end (Home/End would jump to the document ends on macOS) |
| `b` / `w` | ⌥← / ⌥→ | word back / word forward |
| `x` | forward delete | the MacBook has no ⌦ key |
| `1` … `0` `-` `=` | F1 … F12 | the physical F row is media keys |
| Caps Lock | Caps Lock | the real thing, since the base rule repurposes it |

The F row needs no rule of its own: Karabiner's built-in `fn_function_keys` defaults already send the printed media functions for F1 to F12 and the plain F-keys while fn is held. "Use F1, F2, etc. keys as standard function keys" in System Settings must stay off.

Everything not listed passes through untouched. Every keyboard is grabbed, including ones plugged in later; there is no device filter.

### How the config is built

Two rules in `complex_modifications`, nav layer first so its Caps Lock entry wins over the Caps Lock rule:

```jsonc
// Caps Lock
"from":        { "key_code": "caps_lock", "modifiers": { "optional": ["any"] } },
"to":          [{ "key_code": "left_shift", "modifiers": ["left_command", "left_control", "left_option"] }],
"to_if_alone": [{ "select_input_source": { "language": "^fa$" } }],   // twin rule: fa → en
"conditions":  [{ "type": "input_source_if", "input_sources": [{ "language": "^en$" }] }],
"parameters":  { "basic.to_if_alone_timeout_milliseconds": 200 }
```

`to` fires on key down, so Hyper is held the instant Caps Lock goes down and Hyper+h never waits. If Caps Lock comes back up within 200 ms and nothing else was pressed, Karabiner releases the four modifiers and runs `to_if_alone` instead. Two copies of the rule, one per current input source, make the tap a toggle.

```jsonc
// Space
"from":              { "key_code": "spacebar", "modifiers": { "optional": ["any"] } },
"to_if_alone":       [{ "key_code": "spacebar", "halt": true }],
"to_if_held_down":   [{ "set_variable": { "name": "spacefn", "value": 1 } }],
"to_delayed_action": { "to_if_canceled": [{ "key_code": "spacebar" }] },
"to_after_key_up":   [{ "set_variable": { "name": "spacefn", "value": 0 } }],
"parameters":        { "...alone_timeout": 200, "...held_down_threshold": 200, "...delayed_action_delay": 200 }
```

The layer variable is only set after Space has been down for 200 ms, and every nav key carries a `variable_if spacefn == 1` condition. A quick tap sends a space on release (`halt` stops the delayed action from sending a second one). If another key arrives while Space has been down for less than 200 ms, `to_if_canceled` sends the space first and the key goes through unchanged, so fast "a Space b" typing never loses the space or turns `b` into a word jump. This is the pattern from Karabiner's own `to_if_held_down` docs. The price, as before, is that holding Space does not auto-repeat spaces.

The Caps Lock tap uses Karabiner's own `select_input_source` action, so it does not depend on the macOS "Select next source in Input menu" hotkey. (The ctrl+alt+space chord sent from Karabiner did not trigger that hotkey reliably.)

### Install

```sh
brew bundle                     # cask "karabiner-elements"; the .pkg asks for the password
open -a Karabiner-Elements      # first launch requests the approvals below
```

1. General → Login Items & Extensions → Driver Extensions: enable `org.pqrs.Karabiner-DriverKit-VirtualHIDDevice`.
2. Privacy & Security → **Input Monitoring**: enable `karabiner_grabber` (Karabiner asks for it itself).

Karabiner reads `~/.config/karabiner/karabiner.json`, which is already this repo's file through the `~/.config` symlink. Edits to the file are picked up live, nothing to reload. Changes made in the Karabiner settings window are written back to the same file (reformatted, so expect a diff) and a copy goes to `automatic_backups/`, which is gitignored.

### Day to day

- **Karabiner-EventViewer** (bundled app) shows the name of every key as Karabiner sees it and whether a device is grabbed. Use it before guessing at a `key_code`.
- Logs: `/var/log/karabiner/`.
- Settings → Devices lists every keyboard; a device can be excluded from modification there if a dongle or a mouse misbehaves.
- If modifications stop after a wake from sleep on 16.3.0, it is [Karabiner-Elements #4567](https://github.com/pqrs-org/Karabiner-Elements/issues/4567): the grabber matches no devices until a reboot. Rare (the reporter saw 2 in 76 wakes).
- Keep the display-sleep timeout at several minutes (`pmset -g custom`). With `displaysleep 1` the Mac slept after every idle minute, and any remapper has to re-grab the keyboard on each wake.

### History

kanata ran this remap until Nov 2026 (root LaunchDaemon on the standalone Karabiner DriverKit VirtualHIDDevice). It was dropped because kanata on macOS does not pick up keyboards plugged in after it starts, and it reconnects to the driver on every sleep/wake, losing the chord that woke the Mac ([kanata #2094](https://github.com/jtroo/kanata/issues/2094), [#2224](https://github.com/jtroo/kanata/issues/2224)). Karabiner-Elements owns that driver and hot-plugs natively. The `.kbd` config is in git history under `.config/kanata/`.

## skhd

### The map

Hold Caps Lock (= Hyper) and press:

**Launchers**, each jumps to the app's home workspace first:

| Key | App | Workspace |
| --- | --- | --- |
| `b` | Safari | 1 |
| `i` | Rex | 2 |
| `c` | Zed | 3 |
| `a` | ChatGPT | 4 |
| `t` / `m` | Microsoft Teams / Mattermost | 5 |
| `w` | WinBox | 6 |
| `q` | Claude | 3 |
| `v` | Shadowrocket | floats where it is |

**Windows**:

| Key | Does |
| --- | --- |
| `h` `j` `k` `l` | focus left / down / up / right |
| ← ↓ ↑ → | move the window left / down / up / right |
| `-` / `=` | shrink / grow (smart: along the parent's orientation) |
| `/` | tiles layout, toggles horizontal/vertical |
| `,` | accordion layout, toggles horizontal/vertical |
| `f` | fullscreen |

**Workspaces**:

| Key | Does |
| --- | --- |
| `1` … `9`, `0` | go to workspace 1 … 9, 10 |
| `[` / `]` | previous / next workspace on this monitor, wraps around |
| `` ` `` | back and forth between the two most recent |
| right ⌘ + `1` … `0` | move the focused window to that workspace and follow it (left ⌘ + digit is untouched, so browser tab switching still works) |

**Service mode**, `;` then one key:

| Key | Does |
| --- | --- |
| `r` | reset the layout (flatten the tree) |
| `f` | toggle floating / tiling for the focused window |
| ⌫ | close every other window on the workspace |
| `m` | move the whole workspace to the other monitor |
| `h` `j` `k` `l` | join with the neighbour in that direction |
| `.` | reload the AeroSpace config (it also reloads by itself on save, `auto-reload-config = true`) |
| Esc | leave the mode |

**Utilities**:

| Key | Does |
| --- | --- |
| `r` | refresh every Barrly widget |
| `z` | Barrly zen mode (only workspaces, app, clock, battery) |
| `d` | toggle the Dock's autohide delay between 0 and 1000 s, restart the Dock |

Still on ctrl+alt+cmd, for the Logitech mouse's thumb buttons: ← → previous / next workspace, ↑ fullscreen, ↓ tiles layout.

### Why the shifted actions moved

Hyper already contains shift, so "Hyper+shift+something" cannot exist. The old alt+shift bindings became:

- move window: Hyper+arrows instead of alt+shift+hjkl
- move window to workspace: right ⌘ + digit (skhd distinguishes `rcmd` from `lcmd`)
- move workspace to monitor and join-with: inside the service mode

### How the file is built

```
hyper - h : aerospace focus left          # modifiers - key : command
hyper - 0x21 : aerospace workspace …      # punctuation needs ANSI keycodes
:: service @                              # a mode; @ swallows unbound keys while active
hyper - 0x29 ; service                    # ; switches mode instead of running a command
service < r : aerospace …; skhd -k "escape"   # run, then synthesise Esc to leave the mode
service < escape ; main
```

skhd cannot run a command *and* switch mode in one binding, which is why every mode action ends with `skhd -k "escape"`.

Keycodes used: `0x2C` `/`, `0x2B` `,`, `0x1B` `-`, `0x18` `=`, `0x29` `;`, `0x32` `` ` ``, `0x21` `[`, `0x1E` `]`, `0x2F` `.`.

Two AeroSpace CLI details that bit once:

- `workspace next|prev` and `move-node-to-workspace next|prev` need `--no-stdin`. skhd runs commands without a terminal, and AeroSpace 0.20+ refuses an implicit non-TTY stdin on exactly those commands. Plain `workspace 3` and `focus` are unaffected.
- `--wrap-around` on the same two, otherwise `]` is a no-op on the last workspace of a monitor.

### Day to day

```sh
skhd -r                                 # reload after editing skhdrc
cat /tmp/skhd_$USER.err.log             # parse errors and failed commands land here
brew services restart skhd              # if the agent died
```

skhd needs Accessibility (System Settings → Privacy & Security). At login it sometimes aborts once with "secure keyboard entry is enabled by finder" because Finder briefly holds secure input while the login window is up; launchd restarts it and that line in the log can be ignored.

**Never run `skhd -o`** to inspect keys. Observe mode returns NULL for every key event, which eats all keyboard input system-wide until the process is killed, and if it was started in the background nothing but a reboot gets the keyboard back. To see what a key does, bind it to `echo >> /tmp/skhd-test` instead.

## AeroSpace side

`aerospace.toml` is `config-version = 2`. Two things in it exist because the bindings left:

- `persistent-workspaces = ['1' … '6']`. Config version 1 inferred that list from the key bindings; with none left it would be empty and workspaces would disappear from Barrly as soon as they emptied. Workspaces 7 to 10 have no assigned app, so they are left out: they still work on demand and vanish again when empty.
- `mode.main.binding = {}` is present but empty, so AeroSpace grabs no keys and skhd stays the single owner. (The inline form: AeroSpace 0.22 no longer allows empty tables for nested options.)

Window rules use the current `if = 'test %{app-bundle-id} = …'` form. Browsers go to 1, Rex to 2, editors and Claude to 3, ChatGPT to 4, Teams and Mattermost to 5, WinBox to 6; FaceTime, Shadowrocket, IINA, Music, Passwords, LuLu and System Settings float. Workspaces 1 to 4 are pinned to the BenQ when it is connected, 5 and 6 to the built-in display (7 to 10 are left unpinned, because a pinned workspace is kept alive even when empty; they open on the focused monitor), and everything falls back to the built-in display when the laptop is alone.
