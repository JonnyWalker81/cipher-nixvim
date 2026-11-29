-- Port of the nvim-treesitter-textobjects config in lazyvim/plugins/treesitter.lua.
local M = {}

---@type { move: { enable: boolean, set_jumps: boolean, keys: table<string, table<string, string|string[]>> } }
M.opts = nil

---@param ft string
---@param query string
function M.have(ft, query)
  local lang = vim.treesitter.language.get_lang(ft)
  if lang == nil or not vim.treesitter.language.add(lang) then
    return false
  end
  return vim.treesitter.query.get(lang, query) ~= nil
end

-- `opts.move.keys` maps a move method to its keys, and each key to a query.
function M.setup(opts)
  M.opts = opts
  require("nvim-treesitter-textobjects").setup({ move = { set_jumps = opts.move.set_jumps } })
end

-- The keys are buffer-local, and exist only where the filetype has a
-- textobjects query, so `]c` and `]a` keep their built-in meaning elsewhere.
function M.attach(buf)
  local move = M.opts.move
  if not (move.enable and M.have(vim.bo[buf].filetype, "textobjects")) then
    return
  end
  for method, keymaps in pairs(move.keys) do
    for key, query in pairs(keymaps) do
      local queries = type(query) == "table" and query or { query }
      local parts = {}
      for _, q in ipairs(queries) do
        local part = q:gsub("@", ""):gsub("%..*", "")
        part = part:sub(1, 1):upper() .. part:sub(2)
        table.insert(parts, part)
      end
      local desc = table.concat(parts, " or ")
      desc = (key:sub(1, 1) == "[" and "Prev " or "Next ") .. desc
      desc = desc .. (key:sub(2, 2) == key:sub(2, 2):upper() and " End" or " Start")
      vim.keymap.set({ "n", "x", "o" }, key, function()
        if vim.wo.diff and key:find("[cC]") then
          return vim.cmd("normal! " .. key)
        end
        require("nvim-treesitter-textobjects.move")[method](query, "textobjects")
      end, {
        buffer = buf,
        desc = desc,
        silent = true,
      })
    end
  end
end

return M
