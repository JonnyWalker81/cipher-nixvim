-- Glue for diffbandit.nvim: opening reviews, refreshing them, and sending
-- review comments to a CLI agent. The user's own, not a LazyVim port.
local M = {}
local api = vim.api

local function warn(msg)
  Snacks.notify.warn(msg, { title = "DiffBandit" })
end

-- DiffBandit's live session in `tab` (default: the current one), if any. The
-- documented get_session() returns a copy without its windows or methods.
function M.session(tab)
  local state = package.loaded["diffbandit.state"]
  local s = state and state.sessions[tab or api.nvim_get_current_tabpage()]
  return s and not s.disposed and s or nil
end

-- The file `session` shows, relative to its repository.
function M.path(session)
  local queue = session.file_queue
  local entry = queue and queue.entries and queue.entries[session.file_queue_index or queue.index]
  return entry and entry.path
end

-- The worktree of the current file, else of the cwd.
function M.root()
  local name = vim.bo.buftype == "" and api.nvim_buf_get_name(0) or ""
  return (name ~= "" and vim.fs.root(name, ".git")) or vim.fs.root(vim.uv.cwd(), ".git")
end

-- Opens a review from the `diffbandit` command's arguments: {} for what is not
-- committed, { "compare" } for the branch, { "log", "--", path }, ...
function M.open(args, opts)
  local root = opts and opts.root or M.root()
  if not root then
    return warn("Not in a Git repository")
  end
  if vim.g.neorex then
    local call = ('require("cipher.diffbandit").open(%s)'):format(vim.inspect(args, { newline = " ", indent = "" }))
    return require("cipher.neorex").review(root, call)
  end
  local host, err
  if args[1] == "log" then
    -- launch() would fill the current window with the log.
    local paths = vim.list_slice(args, 3)
    host, err = require("diffbandit").git_log({ root = root, pathspecs = paths, max_count = 1000 })
  else
    host, err = require("diffbandit").launch(args, { cwd = root })
  end
  if not host then
    warn(err or "Could not open the diff")
  end
  return host
end

-- The log of the current file, else of the repository.
function M.log_file()
  local name = vim.bo.buftype == "" and api.nvim_buf_get_name(0) or ""
  local root = M.root()
  local path = root and name ~= "" and vim.fs.relpath(root, name)
  if not path then
    return warn("Not a file in a Git repository")
  end
  M.open({ "log", "--", path }, { root = root })
end

-- Quits Neovim with the last DiffBandit view, once one has opened. For a
-- Neovim started only to show a review, as cipher.neorex does.
function M.quit_on_close()
  require("diffbandit.state").quit_on_close = true
  local seen = false
  api.nvim_create_autocmd({ "WinEnter", "WinClosed", "TabClosed" }, {
    group = api.nvim_create_augroup("cipher_diffbandit_quit", {}),
    callback = vim.schedule_wrap(function()
      local live = require("diffbandit.launcher").has_live_view()
      if seen and not live then
        pcall(vim.cmd, "confirm qall")
      end
      seen = seen or live
    end),
  })
end

local function head(root)
  local r = vim.system({ "git", "-C", root, "rev-parse", "HEAD" }, { text = true }):wait()
  return r.code == 0 and vim.trim(r.stdout) or nil
end

-- Reads the changes again. With `quiet`, only the file list, so the cursor
-- stays where it is; the file on the right reloads by itself ('autoread').
-- The left side is HEAD's, so a new commit still reloads everything.
function M.refresh(quiet)
  local s = M.session()
  local queue = s and s.file_queue
  if not (queue and queue.root and s.refresh_git_queue) then
    return quiet or warn("No DiffBandit review in this tab")
  end
  if quiet and (queue.opts or {}).read_only then
    return
  end
  vim.cmd.checktime()
  local now = head(queue.root)
  local same = s.cipher_head == nil or s.cipher_head == now
  s.cipher_head = now
  if quiet and same then
    s:refresh_git_queue(M.path(s), { keep_loaded_file = true })
  else
    s:refresh_git_queue()
  end
end

-- <C-n> and <C-p>: the file list, the left side, the right side, and round.
local function cycle(step)
  local s = M.session()
  if not s then
    return
  end
  local wins = vim.tbl_filter(function(win)
    return win and api.nvim_win_is_valid(win)
  end, { s.panel and s.panel.nav_win or -1, s.left_win or -1, s.right_win or -1 })
  local at = 0
  for i, win in ipairs(wins) do
    if win == api.nvim_get_current_win() then
      at = i
    end
  end
  if #wins > 0 then
    api.nvim_set_current_win(wins[(at - 1 + step) % #wins + 1])
  end
end

-- Sets a key in the diff's two sides, and in its file list if `panel`. The
-- session puts back what a real file's buffer had when it lets go of it.
function M.map(session, mode, lhs, rhs, desc, panel)
  local bufs = { session.left_buf, session.right_buf }
  if panel and session.panel then
    table.insert(bufs, session.panel.nav_buf)
  end
  for _, buf in ipairs(bufs) do
    session:set_buffer_keymap(mode, buf, lhs, rhs, { desc = "DiffBandit: " .. desc, nowait = true, silent = true })
  end
end

local function keys(session)
  M.map(session, "n", "<C-n>", function() cycle(1) end, "Next window", true)
  M.map(session, "n", "<C-p>", function() cycle(-1) end, "Previous window", true)
  require("cipher.pr").keys(session)
end

-- windows.nvim widens the window you enter and keeps the others at
-- 'winminwidth' or more. DiffBandit sets its own widths, some of them one
-- column, so its tabs are left out of both.
local function fixed_widths()
  local util = require("diffbandit.util.nvim")
  local open_tab = util.open_tab
  local usual
  util.open_tab = function(...)
    open_tab(...)
    vim.t.cipher_diffbandit = true
    if vim.o.winminwidth > 1 then
      usual = vim.o.winminwidth
      vim.o.winminwidth = 1
    end
  end
  api.nvim_create_autocmd("TabEnter", {
    group = api.nvim_create_augroup("cipher_diffbandit_widths", {}),
    callback = function()
      if usual then
        vim.o.winminwidth = vim.t.cipher_diffbandit and 1 or usual
      end
    end,
  })
  local widths = require("windows.calculate-layout")
  local autowidth = widths.autowidth
  widths.autowidth = function(...)
    return vim.t.cipher_diffbandit and {} or autowidth(...)
  end
end

-- Sets DiffBandit's options without its setup(), which would load all of it at
-- startup. It applies its highlights itself when it first opens.
function M.setup(opts)
  require("diffbandit.state").set_config(opts)
  fixed_widths()
  local group = api.nvim_create_augroup("cipher_diffbandit", {})
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "DiffBanditSessionOpen",
    callback = vim.schedule_wrap(function(e)
      local s = M.session(e.data.tabpage)
      if not s or s.kind ~= "diff" then
        return
      end
      s.cipher_head = s.file_queue and s.file_queue.root and head(s.file_queue.root)
      -- It binds its keys again for each file and after each action.
      local setup_keymaps = s.setup_keymaps
      s.setup_keymaps = function(...)
        setup_keymaps(...)
        keys(s)
      end
      keys(s)
      require("cipher.pr").show_comments(s.tabpage)
    end),
  })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "DiffBanditFileChanged",
    callback = vim.schedule_wrap(function(e)
      require("cipher.pr").show_comments(e.data.tabpage)
    end),
  })
end

-- rex-relay's keys in a review: comments are DiffBandit's own there, which can
-- sit on either side, and rex-relay sends them to the agent along with any it
-- holds itself. In other buffers, and on a pull request, they are unchanged.
function M.relay()
  local relay, rex, comments = require("rex-relay"), require("rex-relay.rex"), require("rex-relay.comments")
  local function review()
    local s = M.session()
    return s and s.local_review
  end
  local function wrap(name, fn)
    local original = relay[name]
    relay[name] = function(...)
      local r = review()
      if r then
        return fn(r, original, ...)
      end
      return original(...)
    end
  end
  wrap("comment", function(r, _, first, last)
    local win = api.nvim_get_current_win()
    if win ~= r.session.left_win and win ~= r.session.right_win then
      return warn("Comment from the left or right side of the diff")
    end
    require("diffbandit").review_comment({ first, last })
  end)
  local function inspect(r, original)
    if not r:open_drawer() then
      original()
    end
  end
  wrap("edit", inspect)
  wrap("delete", inspect)
  wrap("list", function(r, original)
    if #comments.list() > 0 then
      original()
    else
      r:open_inbox()
    end
  end)
  wrap("send", function(r, original, submit)
    if not r:has_content() then
      return original(submit)
    end
    local held = comments.list()
    rex.with_agent(function(agent)
      local root = r.session.file_queue and r.session.file_queue.root or vim.uv.cwd()
      local text = ("Code review comments from my editor, on %s (%s):\n\n%s\nPlease address each comment."):format(
        root,
        r.scope_label,
        r:format_export("markdown")
      )
      if #held > 0 then
        text = comments.format(held, agent.cwd) .. "\n\n" .. text
      end
      local ok, err = rex.write(agent, text, submit)
      if not ok then
        return vim.notify("rex-relay: " .. err, vim.log.levels.ERROR)
      end
      vim.notify(("rex-relay: sent %d comment(s) to %s"):format(#held + #r.comments, agent.app))
      r:clear()
      relay.clear()
    end)
  end)
end

-- Neogit's diff popup (`d`) knows only Diffview. This stands in for its
-- Diffview module, with the same sections and items.
M.neogit = {
  open = function(section, item, opts)
    if opts and opts.on_close then
      api.nvim_create_autocmd("BufEnter", { buffer = opts.on_close.handle, once = true, callback = opts.on_close.fn })
    end
    local args, path = {}, nil
    if type(item) == "table" then
      args = { item[1] .. ".." .. item[#item] }
    elseif section == "range" then
      args = { item }
    elseif section == "stashes" or section == "commit" or section == "log" or section == "recent" or section == nil then
      args = item and { "show", item:match("^stash@{%d+}") or item:match("%x+") } or {}
    elseif section:match("unmerged$") or section:match("unpulled$") or section:match("unpushed$") then
      args = item and { "show", item:match("%x+") } or {}
    else
      args, path = section == "staged" and { "--cached" } or {}, item
    end
    local session = M.open(args, { root = require("neogit.lib.git").repo.worktree_root })
    if session and path and not vim.g.neorex then
      require("diffbandit").goto_file(path)
    end
  end,
}

return M
