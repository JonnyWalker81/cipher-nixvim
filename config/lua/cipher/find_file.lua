-- Find or create a file, like Emacs (Doom/vertico) find-file, as a Snacks
-- picker. The prompt is a path: the part up to the last "/" picks the folder
-- that is listed, the rest fuzzy-filters it. The prompt starts at the current
-- file's folder, relative to Neovim's cwd ("" at the root).
--   Tab        complete the selection into the prompt (a folder: go into it)
--   Enter      open the selected file, go into the selected folder, or, when
--              nothing matches, open the typed path as a new file
--   Ctrl-j     open the typed path as it is, even when something matches
--   Alt-Enter  the same (Ctrl-n and Down still move down the list)
--   Backspace  after a "/", delete the whole last folder
--   ~/ or //   typed anywhere start over from home or from /
-- A new file is written by `:w`; the cipher_auto_create_dir autocmd makes its
-- folders. A typed path ending in "/" makes that folder and opens it.
local M = {}

-- The path the prompt means: "~/" or "//" typed after other text starts over.
local function effective(text)
  local home = text:match(".*/(~/.*)$")
  if home then return home end
  local root = text:match(".*/(/.*)$")
  return root or text
end

local function absolute(picker, path)
  path = vim.fn.expand(path)
  if path:sub(1, 1) ~= "/" then path = vim.fs.joinpath(picker:cwd(), path) end
  return vim.fs.normalize(path)
end

-- Prompt text "a/b/c" -> folder "a/b/" and the part to match "c".
local function split(text)
  local dir, base = effective(text):match("^(.*/)([^/]*)$")
  return dir or "", base or effective(text)
end

local function set_prompt(picker, text)
  picker.input:set(text, "")
  picker:find()
end

local function open_path(picker, text)
  text = effective(vim.trim(text))
  if text == "" then return end
  local path = absolute(picker, text)
  picker:close()
  vim.schedule(function()
    if text:sub(-1) == "/" then vim.fn.mkdir(path, "p") end
    vim.cmd.edit(vim.fn.fnameescape(path))
  end)
end

local function complete(picker, item)
  item = item or picker:current()
  if not item then return end
  local dir = split(picker.input:get())
  set_prompt(picker, dir .. item.text .. (item.dir and "/" or ""))
end

local function confirm(picker, item)
  if not item then return open_path(picker, picker.input:get()) end
  if item.dir then return complete(picker, item) end
  open_path(picker, split(picker.input:get()) .. item.text)
end

local function backspace(picker)
  local text = picker.input:get()
  if text:sub(-1) ~= "/" then
    return vim.api.nvim_feedkeys(vim.keycode("<BS>"), "n", false)
  end
  set_prompt(picker, text:sub(1, -2):match("^(.*/)") or "")
end

function M.pick()
  local listed -- the folder the finder last listed, absolute
  local start = ""
  if vim.bo.buftype == "" and vim.fn.expand("%") ~= "" then
    local rel = vim.fs.relpath(vim.uv.cwd(), vim.fn.expand("%:p:h"))
    start = rel and (rel == "." and "" or rel .. "/") or (vim.fn.expand("%:p:~:h") .. "/")
  end

  Snacks.picker.pick({
    title = "Find File",
    pattern = start,
    -- Before matching: list the typed folder (refresh when it changed) and
    -- match only the part after the last "/".
    filter = {
      transform = function(picker, filter)
        local dir, base = split(filter.pattern)
        local abs = absolute(picker, dir)
        filter.pattern = base
        if abs ~= listed then
          listed = abs
          return true
        end
      end,
    },
    show_empty = true,
    finder = function()
      local items = {}
      if not listed or vim.fn.isdirectory(listed) == 0 then return items end
      for name, kind in vim.fs.dir(listed) do
        local path = vim.fs.joinpath(listed, name)
        local dir = kind == "directory" or (kind == "link" and vim.fn.isdirectory(path) == 1)
        items[#items + 1] = { text = name, file = path, dir = dir }
      end
      table.sort(items, function(a, b)
        if a.dir ~= b.dir then return a.dir end
        return a.text:lower() < b.text:lower()
      end)
      return items
    end,
    format = "file",
    formatters = { file = { filename_only = true } },
    matcher = { sort_empty = false, fuzzy = true },
    preview = "file",
    confirm = confirm,
    actions = {
      find_file_complete = function(picker, item) complete(picker, item) end,
      find_file_typed = function(picker) open_path(picker, picker.input:get()) end,
      find_file_backspace = backspace,
    },
    win = {
      input = {
        keys = {
          ["<Tab>"] = { "find_file_complete", mode = { "i", "n" } },
          ["<a-CR>"] = { "find_file_typed", mode = { "i", "n" } },
          ["<c-j>"] = { "find_file_typed", mode = { "i", "n" } },
          ["<BS>"] = { "find_file_backspace", mode = { "i" } },
        },
      },
    },
  })
end

return M
