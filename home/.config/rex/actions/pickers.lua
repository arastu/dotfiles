-- Palette pickers that act on the focused pane: jump to a directory, recall
-- a command, run a project task, ssh to a host, forward or kill a port. The lists come from
-- zoxide and the scripts in bin/; the questions are asked with rex.ui.
-- Where there is more than one thing to do with the choice, a second pick
-- asks which, the default first; an `open` argument answers it up front:
-- `rex.bind(key, "ssh_host", { open = "split" })`.

local util = require("core.util")

rex.action{
  name = "zoxide_jump",
  title = "Jump to Directory…",
  description = "Pick a zoxide directory, then cd the focused pane there or open it in a split, tab or session.",
  keywords = "zoxide jump cd directory recent z",
  category = "Tools",
  args = { open = "string?" },
  run = function(ctx, args)
    local items = {}
    for dir in util.run({ "zoxide", "query", "-l" }):gmatch("[^\n]+") do
      if #items == 2000 then break end
      items[#items + 1] = {
        id = dir,
        title = dir:match("([^/]+)/?$") or dir,
        subtitle = util.tilde(dir),
        icon = "folder",
      }
    end
    if #items == 0 then error("zoxide has no directories yet", 0) end

    local dir = util.pick{ title = "Jump to Directory", placeholder = "Filter directories", items = items }
    if not dir then return end
    local name = dir:match("([^/]+)/?$") or dir
    local open = util.choose(util.tilde(dir), {
      { id = "cd", title = "cd Here", icon = "terminal" },
      { id = "split", title = "Open in Split", icon = "plus" },
      { id = "tab", title = "Open in Tab", icon = "plus" },
      { id = "session", title = "Open in Session", icon = "server" },
    }, args.open)
    if not open then return end

    rex.exec(util.resolve({ "zoxide", "add", dir }))
    if open == "split" then
      util.split_right(ctx, nil, dir)
    elseif open == "tab" then
      util.new_tab(name, nil, dir)
    elseif open == "session" then
      return util.open_session(ctx, name, nil, dir)
    else
      util.type(ctx.block_id, "cd '" .. dir:gsub("'", [['\'']]) .. "'\r")
    end
  end,
}

rex.action{
  name = "command_history",
  title = "Command History…",
  description = "Pick a command from zsh history, newest first, and type it at the focused pane's prompt.",
  keywords = "history command recall atuin",
  category = "Tools",
  run = function(ctx)
    local commands, items = {}, {}
    for i, row in ipairs(util.rows("history.sh", { "2000" })) do
      commands[i] = row[1]
      items[i] = { id = tostring(i), title = row[1], icon = "clock" }
    end
    local id = util.pick{ title = "Command History", placeholder = "Filter commands", items = items }
    if not id then return end
    -- Left at the prompt to edit; a multi-line command's ↵ become newlines.
    util.type(ctx.block_id, (commands[tonumber(id)]:gsub("↵", "\n")))
  end,
}

rex.action{
  name = "ssh_host",
  title = "SSH to Host…",
  description = "Pick a host from ~/.ssh/config, then ssh to it in a tab, a split or a session.",
  keywords = "ssh host remote server connect",
  category = "Tools",
  args = { open = "string?" },
  run = function(ctx, args)
    local items = {}
    for _, row in ipairs(util.rows("ssh-hosts.sh")) do
      items[#items + 1] = { id = row[1], icon = "server" }
    end
    if #items == 0 then error("no hosts in ~/.ssh/config", 0) end

    local host = util.pick{ title = "SSH to Host", placeholder = "Filter hosts", items = items }
    if not host then return end
    local open = util.choose("ssh " .. host, {
      { id = "tab", title = "Open in Tab", icon = "plus" },
      { id = "split", title = "Open in Split", icon = "plus" },
      { id = "session", title = "Open in Session", icon = "server" },
    }, args.open)
    if not open then return end

    local command = { "ssh", host }
    if open == "split" then
      util.split_right(ctx, command)
    elseif open == "session" then
      return util.open_session(ctx, host, command)
    else
      util.new_tab(host, command)
    end
  end,
}

-- Forwards with plain ssh, in a tab of its own: closing the tab ends the
-- forward. `ports` is "8080" for the same port on both sides or "3000:8080"
-- for local 3000 to the host's 8080.
rex.action{
  name = "forward_port",
  title = "Forward Port…",
  description = "Pick a host from ~/.ssh/config and a port, then forward it to this machine with ssh -L in a tab.",
  keywords = "port forward tunnel ssh local remote",
  category = "Tools",
  args = { host = "string?", ports = "string?" },
  run = function(ctx, args)
    local host = args.host
    if not host then
      local items = {}
      for _, row in ipairs(util.rows("ssh-hosts.sh")) do
        items[#items + 1] = { id = row[1], icon = "server" }
      end
      if #items == 0 then error("no hosts in ~/.ssh/config", 0) end
      host = util.pick{ title = "Forward Port", placeholder = "Filter hosts", items = items }
      if not host then return end
    end
    local ports = args.ports or util.input{
      title = "Forward from " .. host,
      placeholder = "port, or local:remote (8080 or 3000:8080)",
      confirm = "Forward",
    }
    if not ports or ports == "" then return end
    ports = tostring(ports)
    local l, r = ports:match("^%s*(%d+)%s*:%s*(%d+)%s*$")
    if not l then
      l = ports:match("^%s*(%d+)%s*$")
      r = l
    end
    if not l then error("forward_port: expected a port or local:remote, not " .. ports, 0) end
    util.new_tab(
      "fwd " .. l .. " " .. host,
      { "ssh", "-N", "-o", "ExitOnForwardFailure=yes", "-L", l .. ":localhost:" .. r, host }
    )
    return { host = host, local_port = tonumber(l), remote_port = tonumber(r) }
  end,
}

-- The tasks come from bin/tasks.sh: package.json scripts, Makefile targets
-- and just recipes of the focused pane's directory and of its repository.
rex.action{
  name = "run_task",
  title = "Run Task…",
  description = "Pick a package.json script, Makefile target or just recipe, then run it in the focused pane, a split or a tab.",
  keywords = "task run script npm pnpm bun yarn make just build test dev",
  category = "Tools",
  args = { open = "string?" },
  run = function(ctx, args)
    local cwd = util.require_cwd(ctx)
    local tasks, items = {}, {}
    for i, row in ipairs(util.rows("tasks.sh", nil, cwd)) do
      if i > 2000 then break end
      tasks[i] = { command = row[1], dir = row[4] }
      local where = row[4] ~= cwd and (row[2] .. " in " .. util.tilde(row[4])) or row[2]
      items[i] = {
        id = tostring(i),
        title = row[1],
        subtitle = row[3] ~= "" and row[3] or nil,
        icon = "terminal",
        detail = where,
      }
    end
    if #items == 0 then error("no package.json scripts, Makefile targets or just recipes here", 0) end

    local id = util.pick{ title = "Run Task", placeholder = "Filter tasks", items = items }
    if not id then return end
    local task = tasks[tonumber(id)]
    -- Typing into the pane only runs the task when a shell is at its prompt.
    local choices = {
      { id = "split", title = "Run in Split", icon = "plus" },
      { id = "tab", title = "Run in Tab", icon = "plus" },
    }
    if util.at_prompt(ctx) then
      table.insert(choices, 1, { id = "here", title = "Run Here", icon = "terminal" })
    end
    local open = util.choose(task.command, choices, args.open)
    if not open then return end

    if open == "split" then
      util.split_right(ctx, nil, task.dir, task.command)
    elseif open == "tab" then
      util.new_tab(task.command, nil, task.dir, task.command)
    else
      local line = task.command
      if task.dir ~= cwd then line = "cd " .. util.quote(task.dir) .. " && " .. line end
      util.type(ctx.block_id, line .. "\r")
    end
  end,
}

rex.action{
  name = "kill_port",
  title = "Kill Port…",
  description = "Tick processes listening on TCP ports, then terminate or force kill them.",
  keywords = "port kill lsof listen process server",
  category = "Tools",
  run = function(ctx)
    local items = {}
    for _, row in ipairs(util.rows("ports.sh")) do
      local port, command, pid, addr = row[1], row[2], row[3], row[4]
      items[#items + 1] = {
        id = pid .. ":" .. port,
        title = port .. "  " .. command,
        subtitle = "pid " .. pid .. " · " .. addr,
        icon = "globe",
      }
    end
    if #items == 0 then error("nothing is listening on a TCP port", 0) end

    local picked = util.pick{
      title = "Kill Port",
      placeholder = "Filter by port or command",
      multiple = true,
      confirm = "Kill",
      items = items,
    }
    if not picked or #picked == 0 then return end
    -- A process listening on several ports is listed once per port.
    local command, seen = { "/bin/kill" }, {}
    for _, id in ipairs(picked) do
      local pid = id:match("^(%d+):")
      if not seen[pid] then
        seen[pid] = true
        command[#command + 1] = pid
      end
    end
    local count = #command - 1
    local signal = util.choose("Kill " .. count .. " process" .. (count == 1 and "" or "es"), {
      { id = "-TERM", title = "Terminate", subtitle = "kill", icon = "gear" },
      { id = "-KILL", title = "Force Kill", subtitle = "kill -9", icon = "gear" },
    })
    if not signal then return end
    table.insert(command, 2, signal)
    util.run(command)
  end,
}
