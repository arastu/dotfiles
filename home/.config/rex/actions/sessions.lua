-- Sessions: switching between them, and finding panes across all of them.

local util = require("core.util")

-- The sessions as palette items, the current one marked.
local function session_items(ctx)
  local list, err = rex.call("session.list")
  if not list then error(err, 0) end
  local items = {}
  for _, s in ipairs(list.sessions or {}) do
    items[#items + 1] = {
      id = s.session_id,
      title = s.label,
      icon = "server",
      detail = s.session_id == ctx.session_id and "current" or nil,
    }
  end
  return items
end

rex.action{
  name = "switch_session",
  title = "Switch Session…",
  description = "Pick a session and switch to it.",
  keywords = "session switch picker",
  category = "Sessions",
  run = function(ctx)
    local id = util.pick{
      title = "Switch Session",
      placeholder = "Filter sessions",
      items = session_items(ctx),
    }
    if not id or id == ctx.session_id then return end
    util.select_session(ctx, id)
  end,
}

rex.action{
  name = "kill_session",
  title = "Kill Sessions…",
  description = "Tick sessions and kill them, with everything running in them.",
  keywords = "session kill close destroy",
  category = "Sessions",
  run = function(ctx)
    local ids = util.pick{
      title = "Kill Sessions",
      placeholder = "Filter sessions",
      multiple = true,
      confirm = "Kill",
      items = session_items(ctx),
    }
    for _, id in ipairs(ids or {}) do
      local _, err = rex.call("session.destroy", { session_id = id })
      if err then error(err, 0) end
    end
  end,
}

-- Goes back to the session before this one, like tmux's switch-client -l.
-- Every action notes the session it runs in (core/util.lua's
-- track_sessions), so by now the history's current entry is this session
-- and its previous entry is where you came from.
rex.action{
  name = "last_session",
  title = "Last Session",
  description = "Switch back to the session you were in before this one.",
  keywords = "session last previous toggle back",
  category = "Sessions",
  run = function(ctx)
    local h = util.session_history()
    local target = h.current ~= ctx.session_id and h.current or h.previous
    if not target or target == ctx.session_id then
      error("no previous session yet: switch with Cmd+S, or run any action in another session first", 0)
    end
    local list, err = rex.call("session.list")
    if not list then error(err, 0) end
    for _, s in ipairs(list.sessions or {}) do
      if s.session_id == target then
        util.select_session(ctx, target)
        return { session_id = target, label = s.label }
      end
    end
    error("the previous session is gone", 0)
  end,
}

util.float{
  name = "find_output",
  title = "Find Pane by Output…",
  description = "Search every pane's output with fzf and go to the pane a line came from.",
  keywords = "search grep find output scrollback pane error",
  category = "Sessions",
  script = "find-output.sh",
  bounds = { 0.1, 0.1, 0.8, 0.8 },
}
