-- Floating tools: each opens in the focused pane's directory and closes when
-- the program exits. Their keys toggle: pressed in the float they hide it
-- with its program still running, and pressed again they bring it back. A
-- float belongs to the directory it was opened for, so pressing the key from
-- a pane in another directory replaces it; the ones with keep stay as they
-- are wherever the key is pressed.

local util = require("core.util")
local float = util.float

float{
  name = "scratch_float",
  title = "Scratch Terminal",
  description = "A floating shell in the focused pane's directory.",
  keywords = "scratch terminal float shell",
  toggle = true,
  keep = true,
}

float{
  name = "lazygit_float",
  title = "Lazygit",
  description = "Lazygit for the focused pane's repository, in a float.",
  keywords = "git lazygit float",
  command = { "lazygit" },
  toggle = true,
}

float{
  name = "nvim_float",
  title = "Neovim Here",
  description = "Open the focused pane's directory in Neovim, in a float.",
  keywords = "nvim neovim vim edit editor float",
  command = { "nvim", "." },
  toggle = true,
}

float{
  name = "yazi_float",
  title = "Yazi File Manager",
  description = "Browse the focused pane's directory with yazi, in a float.",
  keywords = "yazi files browse explorer float",
  command = { "yazi" },
  toggle = true,
}

float{
  name = "lazydocker_float",
  title = "Lazydocker",
  description = "Docker containers, images and logs in a float.",
  keywords = "docker lazydocker containers float",
  command = { "lazydocker" },
  toggle = true,
  keep = true,
}

-- Rex's own file browser block rather than a program in a terminal, so it
-- can't go through util.float. Starts in the focused pane's directory unless
-- given a dir, or in ~/Workspace when the pane has none.
rex.action{
  name = "files_float",
  title = "File Browser",
  description = "Rex's file browser for the focused pane's directory, in a float.",
  keywords = "files browser fs explorer workspace float",
  category = "Floats",
  args = { dir = "string?" },
  run = function(ctx, args)
    util.toggle_float(ctx, { label = "files", cwd = args.dir }, function(cwd, label)
      return rex.layout.block{
        flavor = util.files .. ".browser",
        options = { working_dir = cwd or util.workspace },
        label = label,
      }
    end)
  end,
}

-- Asks for a kubectl context in the palette, then opens the TUI in a float.
rex.action{
  name = "kubernetes",
  title = "Kubernetes…",
  description = "Pick a kubectl context, then open it in kdash or k9s (set in bin/k9s.sh).",
  keywords = "kubernetes k8s k9s kdash cluster pods context float",
  category = "Floats",
  args = { context = "string?" },
  run = function(ctx, args)
    local context = args.context
    if not context then
      local items = {}
      for _, row in ipairs(util.rows("k9s.sh", { "--list" })) do
        items[#items + 1] = { id = row[1], icon = "server", detail = row[2] ~= "" and row[2] or nil }
      end
      if #items == 0 then
        error("no kubectl contexts found (check ~/.kube/config and $KUBECONFIG)", 0)
      end
      context = util.pick{ title = "Kubernetes", placeholder = "Filter contexts", items = items }
      if not context then return end
    end
    util.open_float(ctx, { script = "k9s.sh", args = { context } })
  end,
}
