-- Projects: one session per directory under ~/Workspace, with its windows
-- from a layout file (see core/layout.lua).

local util = require("core.util")
local layout = require("core.layout")

-- Opens the project's windows in the current session, for the focused
-- pane's repository, or the default layout when it has no file.
rex.action{
  name = "dev_layout",
  title = "Open Project Layout",
  description = "Open the windows from .rex.json or layouts/<name>.json for the focused pane's repository, or a default editor + shell layout.",
  keywords = "layout dev project windows panes",
  category = "Projects",
  run = function(ctx)
    local dir = util.repo_root(util.focused_cwd(ctx) or util.home)
    local spec = layout.spec(dir, layout.label(dir))
    local windows = layout.windows(spec or layout.default, dir)
    for i, w in ipairs(windows) do
      local created, err = rex.session.new_window{ window_label = w.window_label, layout = w.layout, focus = i == 1 }
      if not created then error(err, 0) end
    end
    return { windows = #windows, dir = dir, layout = spec and "project" or "default" }
  end,
}

-- Open (or switch to) a session for a directory. The label defaults to the
-- directory name. Works from a key or the palette; from the CLI the switch
-- needs Remote Control on.
rex.action{
  name = "project",
  title = "Open Project Session",
  description = "Create a session for the directory (using its .rex.json layout if any), or go to it if the label already exists.",
  category = "Projects",
  args = { dir = "string", label = "string?" },
  run = function(ctx, args)
    local dir = util.expand(args.dir)
    local label = args.label or dir:match("([^/]+)/?$") or dir
    local s = util.find_session(label)
    if not s then
      local windows = layout.windows(layout.spec(dir, label), dir)
      if #windows == 0 then
        windows = { { window_label = "shell", layout = util.shell(nil, dir) } }
      end
      local created, err = rex.call("session.create", {
        label = label,
        initial_windows = windows,
      })
      if not created then error(err, 0) end
      s = { session_id = created.session_id, label = label }
    end
    util.select_session(ctx, s.session_id)
    return { session_id = s.session_id, label = label, dir = dir }
  end,
}

rex.action{
  name = "workspace",
  title = "Open Workspace Project…",
  description = "Open a session for ~/Workspace/NAME.",
  category = "Projects",
  args = { name = "string" },
  run = function(ctx, args)
    return rex.invoke("project", { dir = util.workspace .. "/" .. args.name, label = args.name })
  end,
}

rex.action{
  name = "dotfiles",
  title = "Open Dotfiles Session",
  category = "Projects",
  run = function(ctx, args)
    return rex.invoke("project", { dir = util.dotfiles(), label = "dotfiles" })
  end,
}

-- Asks for a project under ~/Workspace (or the dotfiles checkout, when it
-- lives somewhere else) in the palette and
-- opens its session.
rex.action{
  name = "open_project",
  title = "Open Project…",
  description = "Pick a folder under ~/Workspace and open its session.",
  keywords = "project folder workspace session open picker",
  category = "Projects",
  run = function(ctx)
    local dirs = util.run({
      "/usr/bin/find", util.workspace, "-mindepth", "1", "-maxdepth", "1",
      "-type", "d", "-not", "-name", ".*",
    })
    local items = {}
    local dotfiles = util.dotfiles()
    if dotfiles:sub(1, #util.workspace + 1) ~= util.workspace .. "/" then dirs = dirs .. dotfiles .. "\n" end
    for dir in dirs:gmatch("[^\n]+") do
      items[#items + 1] = {
        id = dir,
        title = layout.label(dir),
        subtitle = util.tilde(dir),
        icon = "folder",
      }
    end
    table.sort(items, function(a, b) return a.title:lower() < b.title:lower() end)

    local dir = util.pick{ title = "Open Project", placeholder = "Filter projects", items = items }
    if not dir then return end
    return util.actions.project.run(ctx, { dir = dir, label = layout.label(dir) })
  end,
}
