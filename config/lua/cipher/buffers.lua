-- <leader>bb: buffers, most recently entered first, like Emacs' switch-to-buffer,
-- so the first entry (the one highlighted) is the buffer you were in before this
-- one and <leader>bb Enter switches back and forth.
--
-- Snacks' own sort_lastused goes by getbufinfo().lastused, which counts whole
-- seconds: buffers entered within the same second tie and come out in any order.
-- So the cipher_buffers_mru autocmd numbers each entry into a listed buffer, and
-- the picker sorts by that (falling back to lastused for buffers not seen yet).
local M = {}

local tick = 0
local entered = {} ---@type table<integer, integer>

function M.touch(buf)
  if vim.bo[buf].buflisted then
    tick = tick + 1
    entered[buf] = tick
  end
end

function M.forget(buf)
  entered[buf] = nil
end

function M.pick()
  Snacks.picker.buffers({
    current = false,
    sort_lastused = false,
    finder = function(opts, ctx)
      local items = require("snacks.picker.source.buffers").buffers(opts, ctx)
      table.sort(items, function(a, b)
        local x, y = entered[a.buf] or 0, entered[b.buf] or 0
        if x ~= y then return x > y end
        if a.info.lastused ~= b.info.lastused then return a.info.lastused > b.info.lastused end
        return a.buf > b.buf
      end)
      return items
    end,
  })
end

return M
