-- Opens a GitHub pull request in Diffview or guh. The user's own, not a
-- LazyVim port.
local M = {}

-- Diffviews showing a pull request: view -> { number, repo, from }. `from` is
-- the guh:// buffer `dv` came from, if any.
local opened = {}
local cleanup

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
--
-- `opts.path` selects that file once Diffview has its file list, and
-- `opts.from` is the buffer `M.back()` returns to.
function M.diffview(number, repo, opts)
  opts = opts or {}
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
        local top = vim.system({ "git", "rev-parse", "--show-toplevel" }, { cwd = cwd, text = true }):wait()
        if opts.path and top.code == 0 then
          table.insert(args, "--selected-file=" .. vim.fn.fnameescape(vim.trim(top.stdout) .. "/" .. opts.path))
        end
        vim.cmd.DiffviewOpen({ args = args })
        local view = require("diffview.lib").get_current_view()
        if not view then
          return
        end
        opened[view] = { number = number, repo = repo, from = opts.from }
        if not cleanup then
          cleanup = function(_, closed)
            M.hide_comments(closed)
            opened[closed] = nil
          end
          DiffviewGlobal.emitter:on("view_closed", cleanup)
          M.follow_comments()
        end
      end)
    end)
  end)
end

-- The Snacks pull request picker, which searches GitHub as you type, with
-- <cr> handing the pick to `open(item)`. `opts` are the picker's own, such as
-- `{ state = "all" }`.
local function pick(title, open, opts)
  Snacks.picker.gh_pr(vim.tbl_extend("force", {
    title = title,
    confirm = function(picker, item)
      picker:close()
      if item then
        open(item)
      end
    end,
  }, opts or {}))
end

-- Pick a pull request and open it in Diffview.
function M.pick(opts)
  pick("Pull Requests (Diffview)", function(item)
    M.diffview(item.number, item.repo)
  end, opts)
end

-- Pick a pull request and open it in guh: its page, diff and comments.
function M.guh(opts)
  pick("Pull Requests (Guh)", function(item)
    vim.cmd.Guh(item.url or ("%s#%d"):format(item.repo, item.number))
  end, opts)
end

-- The pull request a guh:// buffer shows, as "owner/name" and its number:
-- guh://owner/name/pr/N, and its prdiff/, prcomments/ and prlogs/ views.
local function guh_pr(buf)
  local repo, number = vim.api.nvim_buf_get_name(buf):match("^guh:/+([^/]+/[^/]+)/pr%a*/(%d+)$")
  return repo, tonumber(number)
end

-- The file whose section of a guh prdiff/ buffer holds the cursor. Comments on
-- code from an old push or outside the diff sit under pseudo-files named
-- outdated-<id>:<path> and outside-<id>:<path>.
local function guh_file()
  local line = vim.fn.search([[^diff --git a/]], "bcnW")
  local path = line > 0 and vim.fn.getline(line):match("^diff %-%-git a/.- b/(.+)$")
  return path and (path:gsub("^outdated%-[^:]+:", ""):gsub("^outside%-[^:]+:", ""))
end

-- `dv` in a guh pull request buffer: the same pull request in Diffview, side
-- by side, at the file under the cursor in a prdiff/ buffer.
function M.from_guh()
  local buf = vim.api.nvim_get_current_buf()
  local repo, number = guh_pr(buf)
  if not number then
    return Snacks.notify.warn("Not a guh pull request buffer", { title = "Pull Request" })
  end
  local path = vim.api.nvim_buf_get_name(buf):match("/prdiff/%d+$") and guh_file() or nil
  M.diffview(number, repo, { from = buf, path = path })
end

-- Run what `lhs` does with no buffer-local mapping: Diffview maps its keys in
-- each buffer it shows, which would otherwise call itself.
local function global(lhs)
  for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
    if m.lhs == lhs then
      if m.callback then
        return m.callback()
      end
      return vim.api.nvim_feedkeys(vim.keycode(m.rhs), m.noremap == 1 and "n" or "m", false)
    end
  end
  vim.api.nvim_feedkeys(vim.keycode(lhs), "n", false)
end

-- `-` in Diffview: in one showing a pull request, close it and go back to guh,
-- to the buffer `dv` came from (else the pull request's page), at the file
-- Diffview showed. Anywhere else, `fallback()`, or what `-` does outside
-- Diffview.
function M.back(fallback)
  local view = require("diffview.lib").get_current_view()
  local pr = view and opened[view]
  if not pr then
    if fallback then
      return fallback()
    end
    return global("-")
  end
  local file = view:infer_cur_file()
  local path = file and file.path
  vim.cmd.DiffviewClose()
  -- After Diffview and neorex have settled the windows.
  vim.schedule(function()
    local from = pr.from and vim.api.nvim_buf_is_valid(pr.from) and pr.from
    if not from then
      return vim.cmd.Guh(("%s#%d"):format(pr.repo, pr.number))
    end
    local win = vim.fn.bufwinid(from)
    if win ~= -1 then
      vim.api.nvim_set_current_win(win)
    else
      vim.api.nvim_win_set_buf(0, from)
    end
    if path and vim.api.nvim_buf_get_name(from):match("/prdiff/%d+$") then
      vim.api.nvim_win_set_cursor(0, { 1, 0 })
      vim.fn.search([[\V\^diff --git a/\.\* b/]] .. vim.fn.escape(path, [[\]]) .. [[\$]], "cW")
      vim.cmd.normal({ "zt", bang = true })
    end
  end)
end

-- The guh prdiff/ buffer of `pr`, if guh has loaded it.
local function guh_diff(pr)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local repo, number = guh_pr(buf)
    if number == pr.number and repo == pr.repo and vim.api.nvim_buf_get_name(buf):match("/prdiff/%d+$") then
      return buf
    end
  end
end

-- The rows of guh's prdiff/ buffer `buf` that show line `line` of `path`, on
-- `side` "new" (the head) or "old" (the base). A context row has both.
local function guh_row(buf, path, side, line)
  local file, old, new
  for i, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local heading = l:match("^diff %-%-git a/.- b/(.+)$")
    if heading then
      file = heading
    elseif file == path then
      local o, n = l:match("^@@ %-(%d+),?%d* %+(%d+)")
      if n then
        old, new = tonumber(o), tonumber(n)
      elseif old then
        local c = l:sub(1, 1)
        if (c == " " or c == "+") and side == "new" and new == line then
          return i
        end
        if (c == " " or c == "-") and side == "old" and old == line then
          return i
        end
        if c == " " or c == "+" then
          new = new + 1
        end
        if c == " " or c == "-" then
          old = old + 1
        end
      end
    end
  end
end

-- guh's comments on a pull request, shown as diagnostics in its Diffview: on
-- the left for comments on the base, on the right for the head, each led by
-- its author and date. They come from guh's prdiff/ buffer, so guh has to have
-- loaded the pull request (`dv` opens Diffview from there). Comments on code
-- from an old push stay in guh, where they sit at the top of the diff.
local ns = vim.api.nvim_create_namespace("cipher.pr.comments")
local shown = {} -- view -> the buffers given its diagnostics

-- Each diff row of guh's prdiff/ buffer `buf`: its file's path and its line
-- numbers on the base (`old`) and the head (`new`), nil on the side it is not.
local function guh_rows(buf)
  local rows, file, old, new = {}, nil, nil, nil
  for i, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local heading = l:match("^diff %-%-git a/.- b/(.+)$")
    if heading then
      file = not heading:match("^outdated%-") and (heading:gsub("^outside%-[^:]+:", "")) or nil
      old, new = nil, nil
    elseif file then
      local o, n = l:match("^@@ %-(%d+),?%d* %+(%d+)")
      if n then
        old, new = tonumber(o), tonumber(n)
      elseif old then
        local c = l:sub(1, 1)
        if c == " " or c == "+" or c == "-" then
          rows[i] = { path = file, old = c ~= "+" and old or nil, new = c ~= "-" and new or nil }
          old = c ~= "+" and old + 1 or old
          new = c ~= "-" and new + 1 or new
        end
      end
    end
  end
  return rows
end

-- GitHub's UTC time "2026-12-17T03:12:11Z" as local "2026-12-16 19:12".
local function local_time(utc)
  local y, mo, d, h, mi, sec = (utc or ""):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)Z$")
  if not y then
    return utc
  end
  local t = os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = sec })
  local now = os.time()
  return os.date("%Y-%m-%d %H:%M", t + os.difftime(now, os.time(os.date("!*t", now))))
end

-- A thread's comments, each led by its author and when it was last edited.
local function thread_text(comments, fallback)
  local parts = {}
  for _, c in ipairs(comments) do
    local by = c.user or "?"
    if c.updated_at and c.updated_at ~= "" then
      by = by .. " · " .. local_time(c.updated_at)
    end
    table.insert(parts, by .. "\n" .. vim.trim(c.body or ""))
  end
  return #parts > 0 and table.concat(parts, "\n\n") or fallback
end

-- Puts guh's comments on the file `view` shows.
function M.show_comments(view)
  local pr = opened[view]
  local layout, file = view and view.cur_layout, view and view.panel.cur_file
  if not (pr and layout and file) then
    return
  end
  local sides = { LEFT = layout.a and layout.a.file, RIGHT = layout.b and layout.b.file }
  local found = { LEFT = {}, RIGHT = {} }
  local diff, guh_ns = guh_diff(pr), vim.api.nvim_get_namespaces()["guh.comments"]
  if diff and guh_ns then
    local rows = guh_rows(diff)
    for _, d in ipairs(vim.diagnostic.get(diff, { namespace = guh_ns })) do
      local comments = d.user_data and d.user_data.comments or {}
      local side = comments[1] and comments[1].side == "LEFT" and "LEFT" or "RIGHT"
      local key = side == "LEFT" and "old" or "new"
      local first, last
      for r = d.lnum + 1, math.max(d.end_lnum or 0, d.lnum + 1) do
        local row = rows[r]
        if row and row.path == file.path and row[key] then
          first, last = first or row[key], row[key]
        end
      end
      if first then
        table.insert(found[side], {
          lnum = first - 1,
          end_lnum = last - 1,
          col = 0,
          message = thread_text(comments, d.message),
          severity = d.severity,
          source = "guh",
        })
      end
    end
  end
  shown[view] = shown[view] or {}
  for side, f in pairs(sides) do
    if f.bufnr and vim.api.nvim_buf_is_valid(f.bufnr) then
      vim.diagnostic.set(ns, f.bufnr, found[side])
      shown[view][f.bufnr] = true
    end
  end
end

-- Takes them away again as `view` closes.
function M.hide_comments(view)
  for buf in pairs(shown[view] or {}) do
    if vim.api.nvim_buf_is_valid(buf) then
      vim.diagnostic.reset(ns, buf)
    end
  end
  shown[view] = nil
end

-- Shows them as Diffview shows a file, and again as guh reloads them (`R`, or
-- after a comment is posted).
function M.follow_comments()
  local group = vim.api.nvim_create_augroup("cipher_pr_comments", {})
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "DiffviewDiffBufWinEnter",
    callback = vim.schedule_wrap(function()
      M.show_comments(require("diffview.lib").get_current_view())
    end),
  })
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = group,
    pattern = "guh://*/prdiff/*",
    callback = vim.schedule_wrap(function()
      for view in pairs(opened) do
        M.show_comments(view)
      end
    end),
  })
end

-- Enter, on a line or a selection, in a Diffview showing a pull request: comment on
-- those lines through guh, which opens its comment buffer (`ZZ` posts it).
-- The left side comments on the base, the right side on the head. Anywhere
-- else, the key's own meaning.
function M.comment(lhs)
  local view = require("diffview.lib").get_current_view()
  local pr = view and opened[view]
  if not pr then
    return global(lhs)
  end
  local visual = vim.fn.mode():match("^[vV\22]")
  local line1, line2 = vim.fn.line("."), vim.fn.line(visual and "v" or ".")
  line1, line2 = math.min(line1, line2), math.max(line1, line2)
  if visual then
    vim.api.nvim_feedkeys(vim.keycode("<esc>"), "n", false)
  end

  local layout, win = view.cur_layout, vim.api.nvim_get_current_win()
  local side = (layout.b and layout.b.id == win) and "new" or (layout.a and layout.a.id == win) and "old" or nil
  local file = view.panel.cur_file
  if not side or not file then
    return Snacks.notify.warn("Comment from the left or right side of a diff", { title = "Pull Request" })
  end
  local buf = guh_diff(pr)
  if not buf then
    return Snacks.notify.warn("guh has not loaded this pull request: open it there (-) first", { title = "Pull Request" })
  end
  local row1, row2 = guh_row(buf, file.path, side, line1), guh_row(buf, file.path, side, line2)
  if not row1 or not row2 then
    return Snacks.notify.warn(
      "GitHub only takes comments on lines in the pull request's diff (or the file is marked viewed in guh)",
      { title = "Pull Request" }
    )
  end
  -- guh opens its comment buffer by splitting the current window, which has to
  -- show guh's diff: a split of it across the bottom, at those rows, while the
  -- comment is written, tall enough for guh to split again. It closes when the
  -- comment buffer goes (`ZZ` posts, `ZQ` drops).
  local from = vim.api.nvim_get_current_win()
  vim.cmd(("botright %dsplit"):format(math.max(10, math.floor(vim.o.lines / 2))))
  local helper = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(helper, buf)
  vim.api.nvim_win_set_cursor(helper, { row1, 0 })
  vim.api.nvim_create_autocmd("BufWipeout", {
    pattern = "guh://*/comment/*",
    once = true,
    callback = vim.schedule_wrap(function()
      if vim.api.nvim_win_is_valid(helper) then
        vim.api.nvim_win_close(helper, true)
      end
      if vim.api.nvim_win_is_valid(from) then
        vim.api.nvim_set_current_win(from)
      end
    end),
  })
  vim.cmd(("%d,%dGuhComment"):format(row1, row2))
end

-- guh's comment, review and merge buffers stay modified and act when written:
-- writing posts the comment, or aborts it when empty. Under neorex, opening
-- one as a pane runs a command that would leave it: 'autowrite' then writes
-- it at once, and 'confirm' asks whether to save it. Both are off while any
-- is open, so that command fails quietly and the buffer stays. `hold` runs as
-- one appears and `release` as it goes.
local editing, saved = {}, nil

function M.hold(buf)
  if next(editing) == nil then
    saved = { autowrite = vim.o.autowrite, confirm = vim.o.confirm }
    vim.o.autowrite, vim.o.confirm = false, false
  end
  editing[buf] = true
end

function M.release(buf)
  if not editing[buf] then
    return
  end
  editing[buf] = nil
  if next(editing) == nil then
    vim.o.autowrite, vim.o.confirm = saved.autowrite, saved.confirm
  end
end


-- `<leader>gq`: closes guh, which has no quit of its own, by wiping every
-- guh:// buffer. Refuses while a comment, review or merge buffer is open, as
-- wiping one would throw its text away: post it (ZZ) or drop it (ZQ) first.
local drafts = { comment = true, review = true, merge = true }

function M.close_guh()
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if name:match("^guh://") then
      if drafts[name:match("/(%a+)/%d+$") or ""] then
        vim.api.nvim_set_current_buf(buf)
        return Snacks.notify.warn("Post it (ZZ) or drop it (ZQ) first", { title = "Guh" })
      end
      table.insert(bufs, buf)
    end
  end
  for _, buf in ipairs(bufs) do
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
  Snacks.notify.info(("Closed %d guh buffer%s"):format(#bufs, #bufs == 1 and "" or "s"), { title = "Guh" })
end

-- guh's `dd` opens the diff (prdiff/) with its comments (prcomments/) in a
-- window beside it, and leaves the other open once one goes, as `-` takes
-- either up to the pull request or the repo. Closes the other once `buf`, one
-- of the two, is in no window, unless it is the last window of its tab.
local pairs_of = { prdiff = "prcomments", prcomments = "prdiff" }

function M.close_pair(buf)
  local base, feat, id = vim.api.nvim_buf_get_name(buf):match("^(guh://.+)/(%a+)/(%d+)$")
  local other = feat and pairs_of[feat] and ("%s/%s/%s"):format(base, pairs_of[feat], id)
  if not other then
    return
  end
  vim.schedule(function()
    if vim.api.nvim_buf_is_valid(buf) and #vim.fn.win_findbuf(buf) > 0 then
      return
    end
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_get_name(b) == other then
        for _, win in ipairs(vim.fn.win_findbuf(b)) do
          if #vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(win)) > 1 then
            pcall(vim.api.nvim_win_close, win, false)
          end
        end
      end
    end
  end)
end

return M
