-- Port of lazyvim/util/cmp.lua, with the snippet action of extras/coding/mini-snippets.lua.
local M = {}

M.CREATE_UNDO = vim.api.nvim_replace_termcodes("<c-G>u", true, true, true)

function M.create_undo()
  if vim.api.nvim_get_mode().mode == "i" then
    vim.api.nvim_feedkeys(M.CREATE_UNDO, "n", false)
  end
end

-- Each action returns true when it handled the key. Plugins add their own,
-- such as `ai_accept`, when they load.
---@type table<string, fun(): boolean?>
M.actions = {
  snippet_forward = function()
    if MiniSnippets.session.get(false) ~= nil then
      MiniSnippets.session.jump("next")
      return true
    end
  end,
}

---@param actions string[]
---@param fallback? string|fun()
function M.map(actions, fallback)
  return function()
    for _, name in ipairs(actions) do
      if M.actions[name] then
        local ret = M.actions[name]()
        if ret then
          return true
        end
      end
    end
    return type(fallback) == "function" and fallback() or fallback
  end
end

return M
