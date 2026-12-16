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

-- Diffview names a file at a revision diffview://<git dir>/<rev>/<path>.
-- Returns the file's path in the work tree, and the revision when the buffer
-- shows another version than HEAD's, so its line numbers may not match.
function M.real_path(name)
  local rest = name:match("^diffview://(/.*)$")
  if not rest or rest:match("^/panels/") then return name end
  local ok, lib = pcall(require, "diffview.lib")
  local view = ok and lib.get_current_view() or nil
  local ctx = view and view.adapter and view.adapter.ctx
  if not (ctx and ctx.dir and ctx.toplevel) then return name end
  local prefix = ctx.dir .. "/"
  if rest:sub(1, #prefix) ~= prefix then return name end
  local rev, path = rest:sub(#prefix + 1):match("^([^/]+)/(.+)$")
  if not path then return name end
  local head = vim.system({ "git", "-C", ctx.toplevel, "rev-parse", "HEAD" }, { text = true }):wait()
  local at_head = head.code == 0 and vim.startswith(vim.trim(head.stdout), rev)
  return ctx.toplevel .. "/" .. path, not at_head and rev or nil
end

-- rex-relay: repair $REX_BLOCK before it looks for agents, and send work-tree
-- paths for Diffview's buffers instead of diffview:// names.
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

-- Diffview's own windows: its file panel and the diff windows.
local function owned(view)
  local ids = {}
  if view.panel and view.panel.winid then ids[view.panel.winid] = true end
  for _, w in ipairs(view.cur_layout and view.cur_layout.windows or {}) do
    if w.id then ids[w.id] = true end
  end
  return ids
end

local function external(win)
  return api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).external
end

local function scratch(buf)
  return api.nvim_buf_get_name(buf) == "" and not vim.bo[buf].modified
end

-- Puts the file panel on the left at a fifth of the tab and the two diff
-- panes after it. Rex, not Diffview, places neorex's panes. Leaves a tab
-- with other panes in it alone.
local function place_panel(tries)
  if not home.session then return end
  local ls = rex({ "block", "ls", "-s", home.session, "--json" })
  local panel
  for _, b in ipairs(ls and ls.blocks or {}) do
    if b.label == "DiffviewFilePanel" then panel = b end
  end
  local insp = panel and rex({ "session", "inspect", home.session, "--json" })
  local leaves = {}
  for _, w in ipairs(insp and insp.windows or {}) do
    if w.window_id == panel.window_id then
      local function walk(node)
        if not node then return end
        if node.block_id then table.insert(leaves, node) end
        if node.split then
          walk(node.split.before)
          walk(node.split.after)
        end
      end
      for _, layer in ipairs(w.layers or {}) do
        if layer.kind == "tiled" then walk(layer.layout) end
      end
    end
  end
  if #leaves ~= 3 then
    if tries > 0 then vim.defer_fn(function() place_panel(tries - 1) end, 150) end
    return
  end
  table.sort(leaves, function(a, b) return a.rect[1] < b.rect[1] end)
  if leaves[1].block_id == panel.block_id then return end
  local diffs = vim.tbl_filter(function(l) return l.block_id ~= panel.block_id end, leaves)
  local s = home.session
  rex({ "move", "-s", s, diffs[1].block_id, "right", panel.block_id, "--ratio", "80" })
  rex({ "move", "-s", s, diffs[2].block_id, "right", diffs[1].block_id, "--ratio", "50" })
end

-- neorex doesn't show Neovim's tab pages: a window that leaves its tab page
-- keeps its pane, and Neovim carries neorex's windows into whichever tab page
-- becomes current. So Diffview's tab page shows the windows that were open
-- before it as extra panes, and closing Diffview leaves its own windows
-- behind. Close the first while Diffview is open and reopen them after, and
-- close the second.
function M.diffview()
  if not vim.g.neorex then return end
  M.remember_home()
  local before = {}

  DiffviewGlobal.emitter:on("view_opened", function(_, view)
    -- after neorex has made Diffview's new windows into panes
    vim.defer_fn(function()
      if not api.nvim_tabpage_is_valid(view.tabpage) then return end
      local own = owned(view)
      local saved = {}
      for _, win in ipairs(api.nvim_tabpage_list_wins(view.tabpage)) do
        if not own[win] and external(win) then
          local buf = api.nvim_win_get_buf(win)
          if not scratch(buf) and vim.bo[buf].buftype == "" then
            table.insert(saved, {
              buf = buf,
              width = api.nvim_win_get_width(win),
              height = api.nvim_win_get_height(win),
              view = api.nvim_win_call(win, vim.fn.winsaveview),
            })
          end
          pcall(api.nvim_win_close, win, false)
        end
      end
      before[view] = { saved = saved, own = own }
      place_panel(10)
    end, 100)
  end)

  DiffviewGlobal.emitter:on("view_closed", function(_, view)
    local state = before[view] or { saved = {}, own = {} }
    before[view] = nil
    local own = vim.tbl_extend("force", state.own, owned(view))
    vim.schedule(function()
      local restored = {}
      for i, s in ipairs(state.saved) do
        if api.nvim_buf_is_valid(s.buf) then
          local ok, win = pcall(api.nvim_open_win, s.buf, i == 1, {
            external = true,
            border = "none",
            width = s.width,
            height = s.height,
          })
          if ok then
            restored[win] = true
            api.nvim_win_call(win, function() vim.fn.winrestview(s.view) end)
          end
        end
      end
      -- Diffview's windows, and the empty window its :tabnew opens when its
      -- tab page was the only one. Keep one window if nothing else is left.
      local wins = vim.tbl_filter(external, api.nvim_tabpage_list_wins(0))
      local leftover = vim.tbl_filter(function(win)
        if restored[win] then return false end
        local buf = api.nvim_win_get_buf(win)
        return own[win] or vim.startswith(api.nvim_buf_get_name(buf), "diffview://") or scratch(buf)
      end, wins)
      if #leftover > 0 and #leftover == #wins then
        local keep = table.remove(leftover)
        if vim.startswith(api.nvim_buf_get_name(api.nvim_win_get_buf(keep)), "diffview://") then
          api.nvim_win_set_buf(keep, api.nvim_create_buf(true, false))
        end
        api.nvim_set_current_win(keep)
      end
      for _, win in ipairs(leftover) do pcall(api.nvim_win_close, win, true) end
    end)
  end)
end

return M
