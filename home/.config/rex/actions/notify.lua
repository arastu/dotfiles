-- Finish notifications: a watcher (bin/notify.lua) that shows a desktop
-- notification when a long command or Claude Code finishes in a pane you
-- aren't looking at. It runs apart from any pane, so it is started here.

local util = require("core.util")

local function watcher(command, extra)
  local h, err = rex.exec.start({ util.scripts .. "notify.sh", command, extra }, { detach = true })
  if not h then error(err, 0) end
  return h
end

rex.action{
  name = "notifications",
  title = "Finish Notifications",
  description = "Turn desktop notifications for finished long commands and Claude Code on or off.",
  keywords = "notify notification finished done long command claude alert watch",
  category = "Tools",
  args = { set = "string?" },
  run = function(_, args)
    local on = util.run({ util.scripts .. "notify.sh", "status" }):match("on") ~= nil
    local set = args.set or (on and "off" or "on")
    if set ~= "on" and set ~= "off" then error("notifications: set must be on or off, not " .. set, 0) end
    watcher(set == "on" and "start" or "stop"):wait(10)
    return { notifications = set }
  end,
}

-- Back on after Rex restarts, if it was on. The server isn't ready for the
-- watcher while the config is still loading, hence the wait.
watcher("resume", "3")
