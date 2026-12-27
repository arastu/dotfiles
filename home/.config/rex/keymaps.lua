-- Key bindings. Rex's own defaults stay (Cmd+D split, Cmd+K sessions,
-- Cmd+P go to anything, Cmd+Shift+Enter zoom, Alt+Cmd+Arrows focus…);
-- these add to them. Ours all start with Shift+Alt so they never clash with
-- Rex's Cmd-based defaults. `rex keymap` shows the merged result.

-- Floating tools and palette pickers
rex.bind("shift+alt+j", "scratch_float")
rex.bind("shift+alt+g", "lazygit_float")
rex.bind("shift+alt+y", "yazi_float")
rex.bind("shift+alt+f", "files_float")
rex.bind("shift+alt+enter", "open_selected")
rex.bind("shift+alt+v", "quick_look")
rex.bind("shift+alt+t", "run_task")
rex.bind("shift+alt+u", "nvim_float")
rex.bind("shift+alt+cmd+l", "lazydocker_float")
rex.bind("shift+alt+cmd+k", "kubernetes")
rex.bind("shift+alt+z", "zoxide_jump")
rex.bind("cmd+alt+/", "show_keymaps") -- the one Cmd exception: easy to reach for help
rex.bind("shift+alt+cmd+r", "command_history")
rex.bind("shift+alt+cmd+x", "kill_port")
rex.bind("shift+alt+cmd+h", "ssh_host")
rex.bind("shift+alt+cmd+p", "forward_port")
rex.bind("shift+alt+cmd+n", "notifications")

-- Sessions
rex.bind("shift+alt+s", "switch_session")
rex.bind("shift+alt+;", "last_session")
rex.bind("shift+alt+cmd+g", "find_output")

-- Projects and worktrees
rex.bind("shift+alt+o", "open_project")
rex.bind("shift+alt+cmd+o", "open_worktree")
rex.bind("shift+alt+b", "new_worktree")
rex.bind("shift+alt+cmd+b", "remove_worktree")
rex.bind("ctrl+shift+alt+b", "switch_branch")
rex.bind("shift+alt+p", "pr_worktree")
rex.bind("shift+alt+l", "dev_layout")

-- Claude Code
rex.bind("shift+alt+cmd+f", "fork_claude")
rex.bind("shift+alt+cmd+c", "claude_split")
rex.bind("shift+alt+cmd+a", "claude_prompt")
rex.bind("shift+alt+cmd+s", "swarm")

-- Open elsewhere
rex.bind("shift+alt+e", "open_in_finder")
rex.bind("shift+alt+cmd+e", "open_in_zed")

-- Carried over from the Ghostty config
rex.bind("shift+alt+i", "pane.rename")

-- Resize mode: Shift+Alt+R then arrows, Shift for bigger steps, Escape to leave.
-- (Leaves Rex's Cmd bindings alone.)
rex.mode("resize", { exclusive = true })
rex.bind("shift+alt+r", "client.mode.enter", { name = "resize" })
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	rex.bind("resize/" .. dir, "pane.resize", { direction = dir })
	rex.bind("resize/shift+" .. dir, "pane.resize", { direction = dir, amount = 15 })
end
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")

-- "Show Keymaps" lists these; bindings can only be read while the config loads.
require("actions.keymaps").bindings = rex.bindings()
