-- Opens a GitHub pull request in Diffview. The user's own, not a LazyVim port.
local M = {}

-- Runs `cmd` in `cwd` without blocking the editor. Passes its trimmed stdout to
-- `on_ok`, or reports why it failed.
local function run(cmd, cwd, on_ok)
  vim.system(
    cmd,
    { cwd = cwd, text = true },
    vim.schedule_wrap(function(result)
      if result.code == 0 then
        return on_ok(vim.trim(result.stdout))
      end
      local output = vim.trim(result.stderr ~= "" and result.stderr or result.stdout)
      Snacks.notify.error(output, { title = table.concat(cmd, " ", 1, 2) })
    end)
  )
end

-- The remote in `git remote -v` output whose URL is `repo` ("owner/name"), else
-- "origin". In a fork the pull request usually lives on another remote.
local function remote_of(repo, remotes)
  local want = repo:lower()
  for line in vim.gsplit(remotes, "\n") do
    local name, url = line:match("^(%S+)%s+(%S+)")
    if name then
      url = url:lower():gsub("/$", ""):gsub("%.git$", "")
      if vim.endswith(url, "/" .. want) or vim.endswith(url, ":" .. want) then
        return name
      end
    end
  end
  return "origin"
end

-- Fetches pull request `number` of `repo` ("owner/name") and opens Diffview on
-- what it changes relative to its base branch.
--
-- The head goes to refs/pull/<number>/head, which is not a branch, so nothing
-- is checked out. The base is fetched too, so the comparison is against the
-- remote's copy and not a local branch that may be behind. When the pull
-- request is what is checked out, --imply-local makes the right-hand side the
-- working tree, where the language server works. It is left off otherwise:
-- it swaps whichever end is HEAD, so a checkout of the base would put the
-- working tree on the left and show the pull request backwards.
function M.diffview(number, repo)
  local cwd = vim.uv.cwd()
  run({ "git", "remote", "-v" }, cwd, function(remotes)
    local remote = remote_of(repo, remotes)
    local view = { "gh", "pr", "view", tostring(number), "--repo", repo, "--json", "baseRefName", "--jq", ".baseRefName" }
    run(view, cwd, function(base)
      local head = ("refs/pull/%d/head"):format(number)
      local tracking = ("refs/remotes/%s/%s"):format(remote, base)
      Snacks.notify.info(("Fetching #%d from %s"):format(number, remote), { title = "Pull Request" })
      local fetch = { "git", "fetch", remote, ("+refs/heads/%s:%s"):format(base, tracking), ("+%s:%s"):format(head, head) }
      run(fetch, cwd, function()
        local checked_out = vim.system({ "git", "rev-parse", "HEAD", head }, { cwd = cwd, text = true }):wait()
        local revs = vim.split(vim.trim(checked_out.stdout or ""), "\n")
        local args = { tracking .. "..." .. head, "-C" .. cwd }
        if checked_out.code == 0 and revs[1] == revs[2] then
          table.insert(args, 2, "--imply-local")
        end
        vim.cmd.DiffviewOpen({ args = args })
      end)
    end)
  end)
end

-- The Snacks pull request picker, which searches GitHub as you type, with
-- <cr> opening the pull request in Diffview. `opts` are the picker's own, such
-- as `{ state = "all" }`.
function M.pick(opts)
  Snacks.picker.gh_pr(vim.tbl_extend("force", {
    title = "Pull Requests (Diffview)",
    confirm = function(picker, item)
      picker:close()
      if item then
        M.diffview(item.number, item.repo)
      end
    end,
  }, opts or {}))
end

return M
