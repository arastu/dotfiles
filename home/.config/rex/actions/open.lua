-- Open the focused pane's directory in other apps, and what a file browser
-- has selected.

local util = require("core.util")

-- The file browser to read the selection of: the focused pane if it is one,
-- or else, unless focused_only, one in the same window (the files float,
-- hidden or not).
local function browser(ctx, focused_only)
  local flavor = util.files .. ".browser"
  local window, layer = util.locate(ctx.block_id)
  for _, block in ipairs(layer and layer.blocks or {}) do
    if block.block_id == ctx.block_id and block.flavor == flavor then return block.block_id end
  end
  if focused_only then return nil end
  for _, l in ipairs(window and window.layers or {}) do
    for _, block in ipairs(l.blocks or {}) do
      if block.flavor == flavor then return block.block_id end
    end
  end
  error("no file browser in this window (Shift+Alt+F opens one)", 0)
end

-- In a file browser this shows its selection; anywhere else it asks for one
-- of the directory's files (fd's list, so without what .gitignore hides).
rex.action{
  name = "quick_look",
  title = "Quick Look…",
  description = "Show a file in Rex's read-only viewer, in a float: the file browser's selection, or a file picked from the focused pane's directory.",
  keywords = "quick look view preview file viewer peek hex archive zip float",
  category = "Open",
  args = { path = "string?" },
  run = function(ctx, args)
    local path = args.path and util.expand(args.path)
    if not path then
      local b = browser(ctx, true)
      local item = b and util.selected(b)
      path = item and item.path
    end
    if not path then
      local dir = util.require_cwd(ctx)
      local items = {}
      local list = util.run(
        { "fd", "--type", "f", "--hidden", "--exclude", ".git", "--max-results", "2000" },
        { cwd = dir, timeout = 15 }
      )
      for file in list:gmatch("[^\n]+") do
        items[#items + 1] = {
          id = file,
          title = file:match("([^/]+)$") or file,
          subtitle = file,
          icon = "folder",
        }
      end
      if #items == 0 then error("no files in " .. util.tilde(dir), 0) end
      local file = util.pick{ title = "Quick Look", placeholder = "Filter files", items = items }
      if not file then return end
      path = dir .. "/" .. file
    end
    util.view_float(path)
  end,
}

rex.action{
  name = "open_selected",
  title = "Open Selected File…",
  description = "Open what the file browser has selected in Neovim, the viewer, Zed or Finder.",
  keywords = "open selected file browser nvim neovim zed finder reveal",
  category = "Open",
  args = { with = "string?" },
  run = function(ctx, args)
    local item = util.selected(browser(ctx))
    if not item then error("nothing is selected in the file browser", 0) end
    local with = util.choose(util.tilde(item.path), {
      { id = "nvim", title = "Neovim", icon = "terminal" },
      { id = "view", title = "Quick Look", icon = "folder" },
      { id = "zed", title = "Zed", icon = "code" },
      { id = "finder", title = "Reveal in Finder", icon = "folder" },
    }, args.with)
    if not with then return end
    if with == "nvim" then
      local dir = item.kind == "directory" and item.path or item.path:match("^(.+)/[^/]+$") or "/"
      util.open_float(ctx, { command = { "nvim", item.path }, cwd = dir })
    elseif with == "view" then
      util.view_float(item.path)
    elseif with == "zed" then
      util.run({ "zed", item.path })
    elseif with == "finder" then
      util.run({ "open", "-R", item.path })
    else
      error("open_selected: with must be nvim, view, zed or finder, not " .. tostring(with), 0)
    end
  end,
}

rex.action{
  name = "open_in_finder",
  title = "Open in Finder",
  keywords = "finder reveal open directory",
  category = "Open",
  run = function(ctx)
    rex.exec({ "open", util.require_cwd(ctx) })
  end,
}

rex.action{
  name = "open_in_zed",
  title = "Open in Zed",
  keywords = "zed editor open directory project",
  category = "Open",
  run = function(ctx)
    local r, err = rex.exec({ "zed", util.require_cwd(ctx) })
    if not r then error(err, 0) end
  end,
}

rex.action{
  name = "open_repo_on_github",
  title = "Open Repository on GitHub",
  keywords = "github gh repo browser open web",
  category = "Open",
  run = function(ctx)
    local r, err = rex.exec({ "gh", "repo", "view", "--web" }, { cwd = util.require_cwd(ctx), timeout = 10 })
    if not r then error(err, 0) end
    if not r.ok then error(r.stderr, 0) end
  end,
}
