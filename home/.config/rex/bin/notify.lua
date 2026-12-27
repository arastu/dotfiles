-- Desktop notifications for work that finishes while you look elsewhere.
-- Run by bin/notify.sh as `rex do notify.lua --all`, which the "Finish
-- Notifications" action starts and stops. It tells you when
--   * a command that ran for REX_NOTIFY_SECONDS (30) or longer returns to
--     the shell's prompt, and
--   * a program that reports its status to Rex, such as Claude Code, stops
--     working: it is done, or it is waiting for you.
-- Nothing is shown for the pane you are looking at. Clicking a notification
-- brings Rex forward and focuses the pane.

local home = os.getenv("HOME") or ""
package.path = home .. "/.config/rex/?.lua;" .. package.path
local util = require("core.util")

local threshold = tonumber(os.getenv("REX_NOTIFY_SECONDS")) or 30
-- Working spells shorter than this aren't worth a notification.
local min_working = 10

local shells = { zsh = true, bash = true, fish = true, sh = true, login = true }
-- Programs you sit in rather than wait for.
local interactive = {}
for name in ([[
  nvim vim vi nano hx emacs less more man bat fzf sk yazi ranger nnn lf
  lazygit lazydocker tig gitui htop btop top k9s kdash ssh mosh tmux
  claude codex gemini opencode python python3 ipython node bun irb psql
  mysql sqlite3 redis-cli watch tail
]]):gmatch("%S+") do interactive[name] = true end

local function duration(seconds)
  if seconds < 60 then return seconds .. "s" end
  if seconds < 3600 then return math.floor(seconds / 60) .. "m " .. (seconds % 60) .. "s" end
  return math.floor(seconds / 3600) .. "h " .. math.floor(seconds % 3600 / 60) .. "m"
end

local function session_label(session_id)
  local list = rex.call("session.list")
  for _, s in ipairs(list and list.sessions or {}) do
    if s.session_id == session_id then return s.label end
  end
end

-- Whether you are looking at the pane: Rex is the frontmost app, the pane is
-- the focused one of its session, and the session is the one the actions
-- last saw you in. A session switched to with Cmd+K isn't seen until an
-- action runs there, so this can be wrong just after one.
local function watching(ctx)
  local front = rex.exec({ "/bin/sh", "-c", 'lsappinfo info -only bundleid "$(lsappinfo front)"' }, { timeout = 5 })
  if not (front and front.ok and front.stdout:find("com.superlogical.rex", 1, true)) then return false end
  local current = util.session_history().current
  if current and current ~= ctx.session_id then return false end
  local view = rex.session.view{}
  for _, window in ipairs(view and view.windows or {}) do
    if window.window_id == view.active_window_id then
      return window.focused_block_id == ctx.block_id
    end
  end
  return false
end

local notifier = util.resolve({ "terminal-notifier" })[1]
local rex_bin = util.resolve({ "rex" })[1]

local function notify(ctx, title, message)
  if watching(ctx) then return end
  local label = session_label(ctx.session_id)
  local subtitle = label and ("in " .. label) or nil
  local r
  if notifier:find("/", 1, true) then
    local command = {
      notifier, "-title", title, "-message", message,
      "-group", "rex-" .. ctx.block_id,
      "-activate", "com.superlogical.rex",
      "-execute", util.quote(rex_bin) .. " focus " .. util.quote(ctx.block_id),
    }
    if subtitle then
      command[#command + 1] = "-subtitle"
      command[#command + 1] = subtitle
    end
    r = rex.exec(command, { timeout = 10 })
  else
    -- No terminal-notifier: a plain notification that can't be clicked through.
    r = rex.exec({
      "/usr/bin/osascript",
      "-e", "on run argv",
      "-e", "display notification (item 2 of argv) with title (item 1 of argv)",
      "-e", "end run",
      title, subtitle and (message .. " " .. subtitle) or message,
    }, { timeout = 10 })
  end
  rex.log("notify: " .. title .. ": " .. message .. ((r and r.ok) and "" or " (not shown)"))
end

-- The command in the foreground of each pane and when it got there.
local running = {}

rex.on("terminal.process_changed", function(ctx, ev)
  local fg = ev.foreground
  local was = running[ctx.block_id]
  -- Also sent when nothing changed, such as when a client attaches.
  if fg and was and fg.pid == was.pid then return end
  running[ctx.block_id] = fg and { pid = fg.pid, name = fg.name, cwd = fg.cwd, since = os.time() } or nil
  if not (was and fg) then return end

  local name = (was.name or ""):gsub("^%-", "")
  local back_at_prompt = shells[(fg.name or ""):gsub("^%-", "")]
  local took = os.time() - was.since
  if back_at_prompt and not shells[name] and not interactive[name] and took >= threshold then
    notify(ctx, name .. " finished", "after " .. duration(took) .. (was.cwd and (" in " .. util.tilde(was.cwd)) or ""))
  end
end)

-- When each program that reports its status started working.
local working = {}

rex.on("terminal.program_status_changed", function(ctx, ev)
  local record = ev.record or {}
  local key = ctx.block_id .. "/" .. tostring(ev.id)
  if record.state == "working" then
    working[key] = working[key] or os.time()
    return
  end
  local since = working[key]
  working[key] = nil
  if since and os.time() - since >= min_working then
    local app = record.effective_app or record.app or "program"
    local message = record.msg
    if not message or message == "" then message = "after " .. duration(os.time() - since) end
    notify(ctx, app .. " is " .. tostring(record.state or "done"), message)
  end
end)

rex.on("block_closed", function(ctx, ev)
  local id = ev.block_id or ctx.block_id
  if not id then return end
  running[id] = nil
  for key in pairs(working) do
    if key:sub(1, #id + 1) == id .. "/" then working[key] = nil end
  end
end)
