-- Worktrees: managed by wt (Worktrunk), under ~/.worktrees/<repo>/<branch>,
-- with sessions labelled repo/branch. The palette asks the questions; wt
-- itself runs from the bin/ scripts in a float, so its output shows.

local util = require("core.util")

-- Opens the repo/branch session for a branch, creating its worktree first
-- (and the branch too, with create) in a float. With pr, a pull request's
-- number, the worktree is made from the pull request, whose branch is branch.
local function worktree_session(ctx, branch, create, pr)
  local args = { branch, create and "--create" or nil }
  if pr then args = { "pr:" .. pr, branch } end
  util.open_float(ctx, {
    script = "worktree-session.sh",
    args = args,
    bounds = util.sizes.prompt,
  })
end

-- wt's {{ repo }}: the name of the main checkout's directory.
local function repo_name(dir)
  local common = util.run(
    { "git", "rev-parse", "--path-format=absolute", "--git-common-dir" },
    { cwd = dir, timeout = 5 }
  )
  return common:match("([^/]+)/[^/]+%s*$")
end

rex.action{
  name = "new_worktree",
  title = "New Worktree…",
  description = "Ask for a branch, create its worktree with wt, and open a session there.",
  keywords = "worktree branch new create",
  category = "Worktrees",
  args = { branch = "string?" },
  run = function(ctx, args)
    repo_name(util.require_cwd(ctx))
    local branch = args.branch or util.input{
      title = "New worktree",
      placeholder = "branch name",
      confirm = "Create worktree",
    }
    if not branch or branch == "" then return end
    worktree_session(ctx, branch, true)
  end,
}

rex.action{
  name = "open_worktree",
  title = "Open Worktree…",
  description = "Pick any worktree under ~/.worktrees and open its session.",
  keywords = "worktree branch session open picker",
  category = "Worktrees",
  run = function(ctx)
    local dirs, items = {}, {}
    for _, row in ipairs(util.rows("open-worktree.sh")) do
      local label, dir, date = row[1], row[2], row[3]
      dirs[label] = dir
      items[#items + 1] = {
        id = label,
        subtitle = util.tilde(dir),
        icon = "branch",
        detail = date,
      }
    end
    if #items == 0 then error("no worktrees in ~/.worktrees", 0) end

    local label = util.pick{ title = "Open Worktree", placeholder = "Filter by repo/branch", items = items }
    if not label then return end
    return util.open_session(ctx, label, nil, dirs[label])
  end,
}

rex.action{
  name = "remove_worktree",
  title = "Remove Worktree…",
  description = "Pick one of this repository's worktrees and remove it with wt, closing its session.",
  keywords = "worktree branch remove delete",
  category = "Worktrees",
  run = function(ctx)
    local items = {}
    for _, row in ipairs(util.rows("remove-worktree.sh", { "--list" }, util.require_cwd(ctx))) do
      items[#items + 1] = {
        id = row[1],
        subtitle = util.tilde(row[3]),
        icon = "branch",
        detail = row[2],
      }
    end
    if #items == 0 then error("no extra worktrees here", 0) end

    local branch = util.pick{
      title = "Remove Worktree",
      placeholder = "Filter branches",
      confirm = "Remove",
      items = items,
    }
    if not branch then return end
    util.open_float(ctx, { script = "remove-worktree.sh", args = { branch }, bounds = util.sizes.picker })
  end,
}

-- gh lists the pull requests and wt checks the chosen one out, from a fork
-- too (`wt switch pr:N`).
rex.action{
  name = "pr_worktree",
  title = "Open Pull Request…",
  description = "Pick one of this repository's open pull requests and open it as a worktree session.",
  keywords = "pr pull request github gh review worktree checkout",
  category = "Worktrees",
  args = { number = "number?" },
  run = function(ctx, args)
    local dir = util.require_cwd(ctx)
    local prs, err = rex.json.decode(util.run({
      "gh", "pr", "list", "--limit", "200",
      "--json", "number,title,headRefName,author,isDraft",
    }, { cwd = dir, timeout = 30 }))
    if not prs then error("gh pr list: " .. tostring(err), 0) end
    if #prs == 0 then error("no open pull requests here", 0) end

    local branches, items = {}, {}
    for _, pr in ipairs(prs) do
      branches[pr.number] = pr.headRefName
      items[#items + 1] = {
        id = tostring(pr.number),
        title = "#" .. pr.number .. "  " .. pr.title,
        subtitle = pr.headRefName .. " · " .. (pr.author and pr.author.login or "?"),
        icon = "branch",
        detail = pr.isDraft and "draft" or nil,
      }
    end
    local number = args.number
    if not number then
      local id = util.pick{ title = "Open Pull Request", placeholder = "Filter pull requests", items = items }
      if not id then return end
      number = tonumber(id)
    end
    if not branches[number] then error("no open pull request #" .. tostring(number), 0) end
    worktree_session(ctx, branches[number], false, number)
  end,
}

-- Lists local branches and remote ones without a local branch, newest commit
-- first. Switching to a remote one creates its tracking branch.
rex.action{
  name = "switch_branch",
  title = "Switch Branch…",
  description = "Pick a branch of this repository, then switch to it or open it as a worktree session.",
  keywords = "git branch switch checkout worktree picker",
  category = "Worktrees",
  args = { open = "string?" },
  run = function(ctx, args)
    local dir = util.require_cwd(ctx)
    local worktrees, marks, items = {}, {}, {}
    for _, row in ipairs(util.rows("branches.sh", nil, dir)) do
      if #items == 2000 then break end
      local name, mark, date, subject, worktree = row[1], row[2], row[3], row[4], row[5]
      marks[name] = mark
      if worktree ~= "" then worktrees[name] = worktree end
      items[#items + 1] = {
        id = name,
        subtitle = date .. " · " .. subject,
        icon = "branch",
        detail = mark ~= "" and mark or nil,
      }
    end
    if #items == 0 then error("no branches yet", 0) end

    local branch = util.pick{ title = "Switch Branch", placeholder = "Filter branches", items = items }
    if not branch then return end
    local open = util.choose(branch, {
      { id = "switch", title = "Switch Here", icon = "branch" },
      { id = "worktree", title = "Open as Worktree Session", icon = "server" },
    }, args.open)
    if not open then return end

    -- git won't check out a branch another worktree has, so go there instead.
    if open == "switch" and marks[branch] == "here" then return end
    if open == "switch" and not worktrees[branch] then
      util.run({ "git", "switch", branch }, { cwd = dir, timeout = 30 })
    elseif worktrees[branch] then
      return util.open_session(ctx, repo_name(dir) .. "/" .. branch, nil, worktrees[branch])
    else
      worktree_session(ctx, branch)
    end
  end,
}
