-- Port of the linting logic in lazyvim/plugins/linting.lua.
local M = {}

local function debounce(ms, fn)
  local timer = assert(vim.uv.new_timer())
  return function(...)
    local argv = { ... }
    timer:start(ms, 0, function()
      timer:stop()
      vim.schedule_wrap(fn)(unpack(argv))
    end)
  end
end

-- Runs the linters for the current buffer's filetype, the `_` linters when it
-- has none, and the `*` linters always. A linter with a `condition(ctx)` field
-- runs only when that returns true.
function M.lint()
  local lint = require("lint")

  -- nvim-lint resolves the full filetype first and then each dotted part, and
  -- returns its own table, so copy before extending.
  local names = vim.list_extend({}, lint._resolve_linter_by_ft(vim.bo.filetype))
  if #names == 0 then
    vim.list_extend(names, lint.linters_by_ft["_"] or {})
  end
  vim.list_extend(names, lint.linters_by_ft["*"] or {})

  local ctx = { filename = vim.api.nvim_buf_get_name(0) }
  ctx.dirname = vim.fn.fnamemodify(ctx.filename, ":h")
  names = vim.tbl_filter(function(name)
    local linter = lint.linters[name]
    if not linter then
      Snacks.notify.warn("Linter not found: " .. name, { title = "nvim-lint" })
    end
    return linter and not (type(linter) == "table" and linter.condition and not linter.condition(ctx))
  end, names)

  if #names > 0 then
    lint.try_lint(names)
  end
end

M.debounced = debounce(100, M.lint)

return M
