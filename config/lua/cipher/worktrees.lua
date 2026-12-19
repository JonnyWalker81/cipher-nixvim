-- <leader>gW: pick a git worktree and work in it in its own tab.
--
-- Lists the worktrees of the repository the current buffer is in. In a
-- workspace that keeps worktrees/<repo>/<name> beside each <repo>/ (the join
-- workspace), it lists the worktrees of the workspace and all its repos, from
-- any of them. Enter switches to the tab already set to that worktree, or opens
-- a new tab with `:tcd` to it and finds a file there. The preview shows the
-- worktree's status and recent commits.
local M = {}

local function git(dir, args)
  local out = vim.fn.systemlist(vim.list_extend({ "git", "-C", dir }, args))
  return vim.v.shell_error == 0 and out or nil
end

-- `git worktree list --porcelain` as { path, branch, head, detached, prunable }.
local function worktrees(repo)
  local list, current = {}, nil
  for _, line in ipairs(git(repo, { "worktree", "list", "--porcelain" }) or {}) do
    local key, value = line:match("^(%S+)%s?(.*)$")
    if key == "worktree" then
      current = { path = vim.fs.normalize(value) }
      list[#list + 1] = current
    elseif current and key == "HEAD" then
      current.head = value:sub(1, 10)
    elseif current and key == "branch" then
      current.branch = value:gsub("^refs/heads/", "")
    elseif current and key == "detached" then
      current.detached = true
    elseif current and key == "prunable" then
      current.prunable = true
    elseif current and key == "bare" then
      current.bare = true
    end
  end
  return list
end

-- The main checkout of the repository `dir` is in.
local function main_checkout(dir)
  local common = git(dir, { "rev-parse", "--path-format=absolute", "--git-common-dir" })
  return common and common[1] and vim.fs.dirname(vim.fs.normalize(common[1]))
end

-- The repositories to list. In a workspace (a folder with worktrees/<repo> for
-- its repos <repo>), from the workspace or any of its repos, the workspace and
-- all its repos; else the current repository.
local function repositories(root)
  local repos, seen = {}, {}
  local function add(dir)
    local top = dir and main_checkout(dir)
    if top and not seen[top] then
      seen[top] = true
      repos[#repos + 1] = top
    end
  end
  local here = main_checkout(root) or root
  local parent = vim.fs.dirname(here)
  local workspace = vim.uv.fs_stat(here .. "/worktrees") and here
    or vim.uv.fs_stat(parent .. "/worktrees/" .. vim.fs.basename(here)) and parent
  if workspace then
    add(workspace)
    for name, kind in vim.fs.dir(workspace .. "/worktrees") do
      if kind == "directory" and vim.uv.fs_stat(workspace .. "/" .. name .. "/.git") then
        add(workspace .. "/" .. name)
      end
    end
  end
  add(root)
  return repos
end

local function tab_for(dir)
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local nr = vim.api.nvim_tabpage_get_number(tab)
    if vim.fs.normalize(vim.fn.getcwd(-1, nr)) == dir then
      return tab
    end
  end
end

function M.open(dir)
  local tab = tab_for(dir)
  if tab then
    return vim.api.nvim_set_current_tabpage(tab)
  end
  vim.cmd.tabnew()
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  require("fff").find_files({ cwd = dir })
end

function M.pick()
  local root = require("cipher.root").get() or vim.uv.cwd()
  local here = vim.fs.normalize(vim.uv.cwd())
  Snacks.picker.pick({
    title = "Worktrees",
    finder = function()
      local items = {}
      for _, repo in ipairs(repositories(root)) do
        local repo_name = vim.fs.basename(repo)
        for _, tree in ipairs(worktrees(repo)) do
          if not tree.bare then
            local name = tree.path == repo and repo_name or vim.fs.basename(tree.path)
            local branch = tree.branch or (tree.detached and ("detached " .. (tree.head or "")) or "")
            items[#items + 1] = {
              text = table.concat({ repo_name, name, branch }, " "),
              file = tree.path,
              dir = true,
              repo = repo_name,
              name = name,
              branch = branch,
              prunable = tree.prunable,
              current = tree.path == here,
            }
          end
        end
      end
      return items
    end,
    format = function(item)
      local ret = {
        { item.current and "● " or "  ", "SnacksPickerGitBranchCurrent" },
        { item.repo .. "  ", "SnacksPickerDimmed" },
        { item.name, "SnacksPickerDirectory" },
        { "  " },
        { item.branch, "SnacksPickerGitBranch" },
      }
      if item.prunable then
        ret[#ret + 1] = { "  (missing on disk)", "DiagnosticWarn" }
      end
      return ret
    end,
    preview = function(ctx)
      local dir = ctx.item.file
      local lines = { dir, "" }
      vim.list_extend(lines, git(dir, { "status", "--short", "--branch" }) or { "(not on disk)" })
      lines[#lines + 1] = ""
      vim.list_extend(lines, git(dir, { "log", "--oneline", "--decorate", "-n", "30" }) or {})
      ctx.preview:reset()
      ctx.preview:set_lines(lines)
      ctx.preview:set_title(ctx.item.name)
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          M.open(item.file)
        end)
      end
    end,
  })
end

return M
