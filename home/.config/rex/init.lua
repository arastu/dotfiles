-- Rex configuration. Reload with `rex config reload`, check with `rex config check`.
--
--   core/       helpers shared by the actions (util) and project layouts (layout)
--   actions/    custom actions, one file per area; each is in the palette,
--               runnable with `rex do NAME`, and bindable in keymaps.lua
--   keymaps.lua key bindings and key modes
--   layouts/    per-project window layouts, by session label
--   bin/        scripts behind the actions: lists for the palette pickers,
--               work that runs in a float, and the notification watcher
--   plugins/    Rex plugins

require("core.util").track_sessions()

require("actions.floats")
require("actions.pickers")
require("actions.sessions")
require("actions.projects")
require("actions.worktrees")
require("actions.claude")
require("actions.open")
require("actions.notify")
require("actions.keymaps")

require("keymaps")
