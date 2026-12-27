-- Project layouts.
--
-- A project can describe its windows in <repo>/.rex.json, or, to keep it out
-- of the repo, in ~/.config/rex/layouts/<label>.json. See layouts/example.json.
-- Each window has a label and a pane spec; a pane spec is a shell `{}`, a
-- program `{ "command": ["nvim", "."] }`, a shell that types something first
-- `{ "input": "npm run dev" }`, Rex's file browser `{ "files": true }`, or a
-- split `{ "split": "horizontal", "ratio":
-- 0.6, "a": spec, "b": spec }`. `cwd` is relative to the project.

local util = require("core.util")

local M = {}

-- The layout used when a project has no file of its own: a file browser
-- down the left side, then the editor, then a shell.
M.default = {
  windows = {
    {
      label = "code",
      layout = {
        split = "horizontal", ratio = 0.16,
        a = { files = true },
        b = { split = "horizontal", ratio = 0.6, a = { command = { "nvim", "." } }, b = {} },
      },
    },
  },
}

-- The label a directory's session gets. A dot-directory such as ~/.dotfiles
-- is labelled (and looked up in layouts/) without its dot.
function M.label(dir)
  return ((dir:match("([^/]+)/?$") or dir):gsub("^%.", ""))
end

-- The project's layout file, or nil.
function M.spec(dir, label)
  label = label:gsub("^%.", "")
  return util.read_json(dir .. "/.rex.json") or util.read_json(util.config .. "layouts/" .. label .. ".json")
end

local function build(spec, dir)
  spec = spec or {}
  if spec.split then
    local f = spec.split == "vertical" and rex.layout.vertical or rex.layout.horizontal
    return f(spec.ratio or 0.5, build(spec.a, dir), build(spec.b, dir))
  end
  local cwd = dir
  if spec.cwd then
    cwd = spec.cwd:sub(1, 1) == "/" and spec.cwd or (dir .. "/" .. spec.cwd)
  end
  if spec.files then
    return rex.layout.block{ flavor = util.files .. ".browser", options = { working_dir = cwd } }
  end
  return rex.layout.block{
    flavor = util.terminal .. ".shell",
    options = {
      command = util.resolve(spec.command),
      cwd = cwd,
      initial_input = spec.input and (spec.input .. "\n") or nil,
      exit = spec.keep_open and { on_completion = false } or nil,
    },
  }
end

-- The spec's windows as { window_label, layout } pairs for the Rex API.
function M.windows(spec, dir)
  local out = {}
  for _, w in ipairs(spec and spec.windows or {}) do
    out[#out + 1] = { window_label = w.label, layout = build(w.layout, dir) }
  end
  return out
end

return M
