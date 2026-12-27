-- Helpers shared by the action modules: paths, the focused pane, and
-- building shells and floats.

local M = {}

M.terminal = "com.superlogical.terminal"
M.files = "com.superlogical.fs"
M.home = os.getenv("HOME") or ""
M.workspace = M.home .. "/Workspace"
M.config = M.home .. "/.config/rex/"
M.scripts = M.config .. "bin/"

-- Float sizes as { x, y, w, h } fractions of the window.
M.sizes = {
  full = { 0.05, 0.05, 0.9, 0.9 },
  picker = { 0.25, 0.2, 0.5, 0.5 },
  prompt = { 0.3, 0.4, 0.4, 0.2 },
}

function M.expand(path)
  if path:sub(1, 1) == "~" then return M.home .. path:sub(2) end
  return path
end

-- The focused pane's foreground process: name, pid and cwd.
function M.foreground(ctx)
  local proc = rex.block.call(M.terminal, "process", { block_id = ctx.block_id })
  return proc and proc.foreground
end

-- The focused pane's directory, from what the shell last reported or else
-- from its foreground process.
function M.focused_cwd(ctx)
  local pwd = rex.block.call(M.terminal, "pwd", { block_id = ctx.block_id })
  if pwd and pwd.pwd then
    return (pwd.pwd:gsub("^file://[^/]*", ""))
  end
  local fg = M.foreground(ctx)
  if fg and fg.cwd then return fg.cwd end
  -- Not a terminal: a file browser is in the directory of what it has selected.
  local item = M.selected(ctx.block_id)
  return item and (item.path:match("^(.+)/[^/]+$") or "/")
end

-- What is selected in the file browser block_id: { path, kind, name, ... },
-- or nil when the block isn't a file browser or its directory is empty.
function M.selected(block_id)
  local r = rex.block.call(M.files, "selected", { block_id = block_id })
  return r and r.items and r.items[1]
end

-- The window that holds block_id and the layer of it the block is in.
function M.locate(block_id)
  local view, err = rex.session.view{}
  if not view then error(err, 0) end
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then return window, layer end
      end
    end
  end
end

-- Like focused_cwd, but raises when the pane has no directory.
function M.require_cwd(ctx)
  local dir = M.focused_cwd(ctx)
  if not dir then error("no directory for the focused pane", 0) end
  return dir
end

-- Where the tools the floats run are installed. Actions run inside the Rex
-- server, whose PATH is just the system directories (/usr/bin:/bin:...), and
-- ~/.zsh/exports only sets PATH for interactive shells, so a bare "nvim" or
-- "lazygit" would fail with "command not found".
local bin_dirs = {
  M.home .. "/.local/bin", M.home .. "/.bin", M.home .. "/.bun/bin",
  M.home .. "/.cargo/bin", M.home .. "/go/bin",
  "/opt/homebrew/bin", "/opt/homebrew/sbin", "/usr/local/bin",
}

-- command with its program replaced by an absolute path, when one of
-- bin_dirs has it. Programs given with a slash are left alone.
function M.resolve(command)
  if not command or command[1]:find("/", 1, true) then return command end
  for _, dir in ipairs(bin_dirs) do
    local f = io.open(dir .. "/" .. command[1], "r")
    if f then
      f:close()
      local resolved = { unpack(command) }
      resolved[1] = dir .. "/" .. command[1]
      return resolved
    end
  end
  return command
end

-- A terminal layout running command (or an interactive shell) in cwd.
-- input is typed at the shell's prompt and run once it starts.
function M.shell(command, cwd, label, input)
  return rex.layout.block{
    flavor = M.terminal .. ".shell",
    options = {
      command = M.resolve(command),
      cwd = cwd,
      initial_input = input and (input .. "\n") or nil,
    },
    label = label,
  }
end

-- Opens command in a split to the right of the focused pane.
function M.split_right(ctx, command, cwd, input)
  local _, err = rex.session.new_split{
    anchor_id = ctx.block_id,
    direction = "horizontal",
    side = "after",
    layout = M.shell(command, cwd, nil, input),
    focus = true,
  }
  if err then error(err, 0) end
end

local shells = { zsh = true, bash = true, fish = true, sh = true }

-- Whether the focused pane is a shell waiting at its prompt, so that typing
-- a command there runs it.
function M.at_prompt(ctx)
  local fg = M.foreground(ctx)
  return fg ~= nil and shells[(fg.name or ""):gsub("^%-", "")] == true
end

-- text quoted as one word for a shell.
function M.quote(text)
  return "'" .. text:gsub("'", [['\'']]) .. "'"
end

function M.find_session(label)
  local list, err = rex.call("session.list")
  if not list then return nil, err end
  for _, s in ipairs(list.sessions or {}) do
    if s.label == label then return s end
  end
  return nil
end

-- Where "Last Session" remembers switches: the current session on line 1,
-- the one before it on line 2. bin/lib.sh's record_switch writes it too.
local history_file = M.home .. "/.local/state/rex/last-session"

-- The remembered { current, previous } session ids.
function M.session_history()
  local f = io.open(history_file)
  if not f then return {} end
  local current, previous = f:read("*l"), f:read("*l")
  f:close()
  if previous == "" then previous = nil end
  return { current = current, previous = previous }
end

local function record_switch(from, to)
  if from == to then return end
  local f = io.open(history_file, "w")
  if not f then
    rex.exec({ "mkdir", "-p", (history_file:gsub("/[^/]+$", "")) })
    f = io.open(history_file, "w")
    if not f then return end
  end
  f:write(to, "\n", from or "", "\n")
  f:close()
end

-- Shows session id in the app, remembering where we came from.
function M.select_session(ctx, id)
  record_switch(ctx.session_id, id)
  rex.client.queue("session.select", { session_id = id })
end

-- Rex doesn't report which session the app shows, so a switch made with
-- Cmd+K goes unseen. Noting the session every action runs in catches it the
-- next time any action runs there.
function M.note_session(ctx)
  local current = M.session_history().current
  if ctx.session_id and ctx.session_id ~= current then
    record_switch(current, ctx.session_id)
  end
end

-- The specs of the actions defined after track_sessions, by name; "Show
-- Keymaps" reads their titles and categories.
M.actions = {}

-- Makes every rex.action defined after this call note its session first.
function M.track_sessions()
  local action = rex.action
  rex.action = function(spec)
    M.actions[spec.name] = spec
    local run = spec.run
    spec.run = function(ctx, args)
      M.note_session(ctx)
      return run(ctx, args)
    end
    return action(spec)
  end
end

-- Runs command (its program looked up as in resolve) and returns its output,
-- raising with what it printed to stderr when it fails.
function M.run(command, opts)
  local r, err = rex.exec(M.resolve(command), opts or { timeout = 15 })
  if not r then error(err, 0) end
  if not r.ok then
    local msg = (r.stderr ~= "" and r.stderr or r.stdout):gsub("%s+$", "")
    error(msg ~= "" and msg or (command[1] .. " failed"), 0)
  end
  return r.stdout
end

-- Where the dotfiles repo is checked out, wherever that is: init.lua is a
-- symlink into it (repo/home/.config/rex/init.lua), so resolve it and go up.
function M.dotfiles()
  local zsh = "print -rn -- ${${:-$HOME/.config/rex/init.lua}:A:h:h:h:h}"
  return (M.run({ "/bin/zsh", "-fc", zsh }):gsub("%s+$", ""))
end

-- The rows a script in bin/ prints: a list of rows, each a list of its
-- tab-separated fields. args go to the script, which runs in cwd.
function M.rows(script, args, cwd)
  local command = { M.scripts .. script }
  for _, arg in ipairs(args or {}) do command[#command + 1] = arg end
  local rows = {}
  for line in M.run(command, { cwd = cwd, timeout = 15 }):gmatch("[^\n]+") do
    local fields = {}
    for field in (line .. "\t"):gmatch("(.-)\t") do fields[#fields + 1] = field end
    rows[#rows + 1] = fields
  end
  return rows
end

-- How long the app takes to put the command palette away after an answer.
-- A pane opened sooner than this loses focus to the pane the palette was
-- opened from, when the palette hands focus back. Actions can't sleep, so
-- the wait is a sleep(1).
local settle = "0.25"

local function answer(ask, opts)
  local value, why, detail = ask(opts)
  if value == nil then
    if why == "cancelled" then return nil end
    error((opts.title or "prompt") .. ": " .. tostring(why) .. " " .. (detail or ""), 0)
  end
  rex.exec({ "/bin/sleep", settle })
  return value
end

-- rex.ui.pick and rex.ui.input (the command palette), returning nil when
-- the person cancels and raising when the prompt can't be shown. Like
-- rex.ui, they only work in an action's run function and what it calls
-- directly, not through rex.invoke.
function M.pick(opts) return answer(rex.ui.pick, opts) end
function M.input(opts) return answer(rex.ui.input, opts) end

-- Asks which of choices to do, a list of { id, title, icon }, the default
-- first. preset (an action's argument) answers without asking.
function M.choose(title, choices, preset)
  if preset then return preset end
  return M.pick{ title = title, items = choices }
end

-- "~/x" for a path under the home directory.
function M.tilde(path)
  if path:sub(1, #M.home) == M.home then return "~" .. path:sub(#M.home + 1) end
  return path
end

-- Types text at a terminal pane's prompt.
function M.type(block_id, text)
  local _, err = rex.block.call(M.terminal, "write", { block_id = block_id, data = text })
  if err then error(err, 0) end
end

-- Opens a tab running command (or a shell) in cwd.
function M.new_tab(label, command, cwd, input)
  local _, err = rex.session.new_window{
    window_label = label,
    layout = M.shell(command, cwd, nil, input),
    focus = true,
  }
  if err then error(err, 0) end
end

-- Finds or creates the session labelled label, with command (or a shell)
-- in cwd, and switches to it.
function M.open_session(ctx, label, command, cwd)
  local s, err = M.find_session(label)
  if err then error(err, 0) end
  if not s then
    s, err = rex.call("session.create", {
      label = label,
      initial_windows = { { window_label = "shell", layout = M.shell(command, cwd) } },
    })
    if not s then error(err, 0) end
  end
  M.select_session(ctx, s.session_id)
  return { session_id = s.session_id, label = label }
end

-- Reads a JSON file, or returns nil.
function M.read_json(path)
  local f = io.open(path)
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  local value, err = rex.json.decode(text)
  if not value then error(path .. ": " .. tostring(err), 0) end
  return value
end

-- The git repository containing dir, or dir itself.
function M.repo_root(dir)
  local r = rex.exec({ "git", "rev-parse", "--show-toplevel" }, { cwd = dir, timeout = 5 })
  if r and r.ok then return (r.stdout:gsub("%s+$", "")) end
  return dir
end

-- Opens a floating pane in spec.cwd, or else the focused pane's directory,
-- running spec.command or a shell. spec.bounds defaults to nearly the whole
-- window. spec.script names a file in bin/ to run instead of spec.command,
-- and spec.args are appended to either. spec.label names the pane.
function M.open_float(ctx, spec)
  local command = spec.script and { M.scripts .. spec.script } or spec.command
  if command and spec.args then
    command = { unpack(command) }
    for _, arg in ipairs(spec.args) do command[#command + 1] = arg end
  end
  local _, err = rex.session.new_layer{
    bounds = spec.bounds or M.sizes.full,
    layout = M.shell(command, spec.cwd or M.focused_cwd(ctx), spec.label),
    focus = true,
  }
  if err then error(err, 0) end
end

-- Shows path in Rex's read-only viewer, in a float: a file as text, hex or a
-- card, a folder or an archive as a list of what is inside.
function M.view_float(path)
  local _, err = rex.session.new_layer{
    bounds = M.sizes.full,
    layout = rex.layout.block{
      flavor = "com.superlogical.viewer.file",
      options = { path = path },
      label = "view " .. (path:match("([^/]+)/?$") or path),
    },
    focus = true,
  }
  if err then error(err, 0) end
end

-- Shows, hides or opens the one float labelled spec.label in the focused
-- pane's window:
--   focused          hide it (minimized, so its program keeps running)
--   hidden or behind bring it back, if it was opened for the focused pane's
--                    directory or spec.keep is set; otherwise replace it
--   not there        open it, with the layout open(cwd, label) returns
-- The float's pane is labelled "label ~/its/directory" (just the label with
-- spec.keep), which is how it is found again and how its directory is known,
-- so renaming the pane makes the next press open a new one.
function M.toggle_float(ctx, spec, open)
  local label = spec.label
  local function mine(layer)
    local l = layer.kind == "floating" and layer.blocks and layer.blocks[1] and layer.blocks[1].label
    return l and (l == label or l:sub(1, #label + 1) == label .. " ") and l
  end
  local function check(_, err) if err then error(err, 0) end end

  local window, focused = M.locate(ctx.block_id)
  if focused and mine(focused) and focused.state ~= "minimized" then
    check(rex.session.set_layer_state{ layer_id = focused.layer_id, state = "minimized" })
    return
  end

  local cwd = spec.cwd or M.focused_cwd(ctx)
  local want = (spec.keep or not cwd) and label or (label .. " " .. M.tilde(cwd))
  for _, layer in ipairs(window and window.layers or {}) do
    local found = mine(layer)
    if found == want then
      check(rex.session.set_layer_state{ layer_id = layer.layer_id, state = "normal", focus = true })
      return
    elseif found then
      check(rex.session.close_layer{ layer_id = layer.layer_id })
    end
  end
  check(rex.session.new_layer{
    bounds = spec.bounds or M.sizes.full,
    layout = open(cwd, want),
    focus = true,
  })
end

-- Defines an action that opens spec as a float (see open_float). With
-- spec.toggle the action shows and hides one float instead of opening a new
-- one each time (see toggle_float); spec.keep also keeps it across
-- directories.
function M.float(spec)
  spec.label = spec.label or spec.name:gsub("_float$", "")
  rex.action{
    name = spec.name,
    title = spec.title,
    description = spec.description,
    keywords = spec.keywords,
    category = spec.category or "Floats",
    run = function(ctx)
      if not spec.toggle then return M.open_float(ctx, spec) end
      M.toggle_float(ctx, spec, function(cwd, label)
        return M.shell(spec.command, cwd, label)
      end)
    end,
  }
end

return M
