-- Glue for neorex, which shows each Neovim window as its own Rex pane, and
-- for rex-relay, which finds agents through the pane in $REX_BLOCK. The
-- user's own, not a LazyVim port.
local M = {}
local api = vim.api

local function rex(args)
  local r = vim.system(vim.list_extend({ "rex" }, args), { text = true }):wait()
  if r.code ~= 0 then return nil end
  local ok, out = pcall(vim.json.decode, r.stdout)
  return ok and out or nil
end

-- The Rex session and tab Neovim started in. Read at startup: neorex leaves
-- $REX_BLOCK on the pane it was launched from, and once that pane closes
-- Rex can no longer say which session it was in.
local home = {}

function M.remember_home()
  if (vim.env.REX_BLOCK or "") == "" then return end
  vim.system({ "rex", "whoami", "--json" }, { text = true }, function(r)
    local ok, me = pcall(vim.json.decode, r.stdout or "")
    if r.code == 0 and ok and type(me) == "table" then
      home.session, home.window = me.session_id, me.window_id
    end
  end)
end

-- Points $REX_BLOCK at an open pane in Neovim's tab when its pane has closed:
-- one with no agent in it, because rex-relay leaves $REX_BLOCK's pane out of
-- the agents it offers.
function M.ensure_block()
  if not home.session or (vim.env.REX_BLOCK or "") == "" then return end
  local ls = rex({ "block", "ls", "-s", home.session, "--json" })
  if not ls then return end
  for _, b in ipairs(ls.blocks or {}) do
    if b.block_id == vim.env.REX_BLOCK then return end
  end
  for _, b in ipairs(ls.blocks or {}) do
    if b.window_id == home.window then
      local st = rex({ "block", "call", "-s", home.session, "-b", b.block_id, "program_status" })
      local rec = st and st.records and st.records[1]
      if not (rec and rec.app) then
        vim.env.REX_BLOCK = b.block_id
        return
      end
    end
  end
end

-- DiffBandit names a side that is not a file on disk "<path> (<revision>)",
-- with " [n]" after it when that is taken. Returns the file's path, and the
-- revision when it is not HEAD, so its line numbers may not match.
function M.real_path(name)
  local path, rev = name:gsub(" %[%d+%]$", ""):match("^(/.+) %((.-)%)$")
  if not path or vim.uv.fs_stat(name) then return name end
  return path, rev ~= "HEAD" and rev or nil
end

-- rex-relay: repair $REX_BLOCK before it looks for agents, and send work-tree
-- paths for DiffBandit's buffers instead of their names.
function M.relay()
  M.remember_home()
  local rr = require("rex-relay.rex")
  for _, name in ipairs({ "agents", "focus" }) do
    local f = rr[name]
    rr[name] = function(...)
      M.ensure_block()
      return f(...)
    end
  end
  local comments = require("rex-relay.comments")
  local location = comments.location
  comments.location = function(file, ...)
    local path, rev = M.real_path(file)
    local loc = location(path, ...)
    return rev and (loc .. " (at " .. rev .. ")") or loc
  end
end

-- Runs `call` (Lua) in a plain Neovim in a new Rex tab, at `root`. DiffBandit
-- draws one diff with about ten windows, and neorex would make a pane of each.
-- The tab closes with the review.
function M.review(root, call)
  local session = home.session or vim.env.REX_BLOCK
  local lua = ('lua require("cipher.diffbandit").quit_on_close() %s'):format(call)
  local cmd = { "rex", "window", "new", "-s", session, "-c", root, "review", "--", vim.fn.exepath("nvim"), "-c", lua }
  vim.system(cmd, { text = true }, vim.schedule_wrap(function(r)
    if r.code ~= 0 then
      vim.notify("Could not open the review tab: " .. vim.trim(r.stderr), vim.log.levels.ERROR)
    end
  end))
end

return M
