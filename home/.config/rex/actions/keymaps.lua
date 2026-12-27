-- Show Keymaps: the config's key bindings in the command palette, with each
-- action's title; choosing one runs it.

local util = require("core.util")

local M = {}

-- The bindings to list. rex.bindings() only works while the config loads, so
-- keymaps.lua hands them over once it has made them all.
M.bindings = {}

local glyphs = {
  cmd = "⌘", super = "⌘", shift = "⇧", alt = "⌥", option = "⌥", opt = "⌥",
  ctrl = "⌃", control = "⌃",
  left = "←", right = "→", up = "↑", down = "↓",
  enter = "↵", ["return"] = "↵", escape = "⎋", esc = "⎋", tab = "⇥",
  space = "␣", backspace = "⌫", delete = "⌦",
}
-- Modifiers in the order macOS menus show them.
local order = { ["⌃"] = 1, ["⌥"] = 2, ["⇧"] = 3, ["⌘"] = 4 }

-- "alt+shift+cmd+g" -> "⌥⇧⌘G"
local function keycaps(key)
  return (key:gsub("%S+", function(chord)
    local mods, rest = {}, {}
    for part in chord:gmatch("[^+]+") do
      local glyph = glyphs[part]
      if order[glyph] then
        mods[#mods + 1] = glyph
      else
        rest[#rest + 1] = glyph or part:upper()
      end
    end
    table.sort(mods, function(a, b) return order[a] < order[b] end)
    return table.concat(mods) .. table.concat(rest)
  end))
end

-- { direction = "left", amount = 15 } -> "amount=15 direction=left"
local function argtext(args)
  local parts = {}
  for k, v in pairs(args or {}) do parts[#parts + 1] = k .. "=" .. tostring(v) end
  table.sort(parts)
  return table.concat(parts, " ")
end

local icons = {
  Floats = "terminal", Tools = "terminal", Sessions = "server",
  Projects = "folder", Worktrees = "branch", Claude = "star", Open = "link",
  Help = "tag",
}

-- Action names to { title, description, category }: the config's own actions,
-- and the app's built-in ones such as pane.resize when the app is attached.
local function known_actions(ctx)
  local known = {}
  for name, spec in pairs(util.actions) do known[name] = spec end
  local list = rex.call("session.list_clients", { session_id = ctx.session_id })
  for _, client in ipairs(list and list.clients or {}) do
    if client.info and client.info.kind == "app" then
      local app = rex.call("client.inspect", { client_id = client.client_id })
      for _, a in ipairs(app and app.actions or {}) do
        known[a.name] = known[a.name] or a
      end
      break
    end
  end
  return known
end

local function items(ctx)
  local known, list = known_actions(ctx), {}
  for i, b in ipairs(M.bindings) do
    local a = known[b.action] or {}
    local args = argtext(b.args)
    local title = a.title or b.action
    if args ~= "" then title = title .. " (" .. args .. ")" end
    local category = b.mode and ("Mode · " .. b.mode) or a.category or "Other"
    local subtitle = category
    if a.description and a.description ~= "" then
      subtitle = category .. " · " .. a.description
    end
    list[#list + 1] = {
      id = tostring(i),
      title = title,
      subtitle = subtitle,
      icon = b.mode and "gear" or icons[a.category] or "code",
      detail = keycaps(b.key),
    }
  end
  return list
end

rex.action{
  name = "show_keymaps",
  title = "Show Keymaps",
  description = "Search the config's key bindings; Enter runs one.",
  keywords = "keys keymap bindings shortcuts help cheatsheet",
  category = "Help",
  run = function(ctx)
    local id = util.pick{
      title = "Keymaps",
      placeholder = "Filter by title, category or key",
      confirm = "Run",
      items = items(ctx),
    }
    if not id then return end

    -- The app's own actions (pane.split, client.mode.enter, …) and block
    -- actions are for the app to perform. The config's are called directly
    -- rather than through rex.invoke, where their own prompts would fail.
    local b = M.bindings[tonumber(id)]
    local action = util.actions[b.action]
    if action then
      return action.run(ctx, b.args or {})
    elseif b.action:find(".", 1, true) then
      rex.client.queue(b.action, b.args or {})
    else
      return rex.invoke(b.action, b.args or {})
    end
  end,
}

return M
