-- Claude Code: start, prompt, fork, and swarm agents beside the focused pane.

local util = require("core.util")

-- Splits a fork of the focused pane's Claude session to the right. The
-- session is found by the pid Claude writes to ~/.claude/sessions.
rex.action{
  name = "fork_claude",
  title = "Fork Claude Session",
  description = "Split the focused pane and resume a fork of its Claude Code session.",
  keywords = "claude fork split session resume",
  category = "Claude",
  run = function(ctx)
    local fg = util.foreground(ctx)
    if not fg or fg.name ~= "claude" then
      error("the focused pane isn't running claude", 0)
    end
    local path = util.home .. "/.claude/sessions/" .. fg.pid .. ".json"
    local info = util.read_json(path)
    if not info then error("no claude session file at " .. path, 0) end
    if not info.sessionId then error("no sessionId in " .. path, 0) end
    util.split_right(ctx, { "claude", "--resume", info.sessionId, "--fork-session" }, fg.cwd)
  end,
}

-- Starts Claude Code in a split beside the focused pane, in its directory,
-- optionally with a prompt: `rex do claude_split prompt="fix the tests"`.
rex.action{
  name = "claude_split",
  title = "Claude Code in Split",
  description = "Open a split to the right running claude in the focused pane's directory.",
  keywords = "claude code agent split new",
  category = "Claude",
  args = { prompt = "string?" },
  run = function(ctx, args)
    local command = { "claude" }
    if args.prompt and args.prompt ~= "" then command[2] = args.prompt end
    util.split_right(ctx, command, util.focused_cwd(ctx))
  end,
}

rex.action{
  name = "claude_prompt",
  title = "Claude Code with Prompt…",
  description = "Ask for a prompt, then start claude with it in a split beside the focused pane.",
  keywords = "claude code agent prompt ask split",
  category = "Claude",
  run = function(ctx)
    local prompt = util.input{
      title = "Claude Code",
      placeholder = "What should Claude do here?",
      confirm = "Start Claude",
    }
    if not prompt or prompt == "" then return end
    util.split_right(ctx, { "claude", prompt }, util.focused_cwd(ctx))
  end,
}

-- Asks for the branches and a prompt in the palette; bin/swarm.sh then makes
-- the worktrees and tabs in a float, so wt's progress shows.
rex.action{
  name = "swarm",
  title = "Agent Swarm…",
  description = "Create a worktree per branch with wt and start claude in a tab for each, with the same prompt.",
  keywords = "claude agents swarm parallel worktrees branches",
  category = "Claude",
  run = function(ctx)
    util.run({ "git", "rev-parse", "--git-dir" }, { cwd = util.require_cwd(ctx), timeout = 5 })
    local branches = util.input{
      title = "Agent swarm: branches",
      placeholder = "space separated: fix-auth add-cache …",
      confirm = "Next",
    }
    if not branches or branches == "" then return end
    local prompt = util.input{
      title = "Agent swarm: prompt for every agent",
      placeholder = "optional",
      confirm = "Start agents",
    }
    if not prompt then return end
    util.open_float(ctx, {
      script = "swarm.sh",
      args = { branches, prompt },
      bounds = { 0.2, 0.3, 0.6, 0.4 },
    })
  end,
}
