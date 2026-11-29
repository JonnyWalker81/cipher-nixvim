-- Port of lazyvim/util/lsp.lua, lazyvim/plugins/lsp/keymaps.lua and the buffer features in lazyvim/plugins/lsp/init.lua.
local M = {}

---@param opts? cipher.Formatter|{filter?: (string|vim.lsp.get_clients.Filter)}
---@return cipher.Formatter
function M.formatter(opts)
  opts = opts or {}
  local filter = opts.filter or {}
  filter = type(filter) == "string" and { name = filter } or filter
  ---@cast filter vim.lsp.get_clients.Filter
  local ret = {
    name = "LSP",
    primary = true,
    priority = 1,
    format = function(buf)
      M.format(vim.tbl_extend("force", {}, filter, { bufnr = buf }))
    end,
    sources = function(buf)
      local clients = vim.lsp.get_clients(vim.tbl_extend("force", {}, filter, { bufnr = buf }))
      ---@param client vim.lsp.Client
      local ret = vim.tbl_filter(function(client)
        return client:supports_method("textDocument/formatting")
          or client:supports_method("textDocument/rangeFormatting")
      end, clients)
      ---@param client vim.lsp.Client
      return vim.tbl_map(function(client)
        return client.name
      end, ret)
    end,
  }
  return vim.tbl_extend("force", ret, opts)
end

-- Goes through conform because it diffs the LSP edits before applying them.
---@param opts? {timeout_ms?: number, format_options?: table}|vim.lsp.get_clients.Filter
function M.format(opts)
  opts = vim.deepcopy(opts or {})
  -- conform only reads `formatters_by_ft` when this is nil.
  opts.formatters = nil
  require("conform").format(opts)
end

M.action = setmetatable({}, {
  __index = function(_, action)
    return function()
      vim.lsp.buf.code_action({
        apply = true,
        context = {
          only = { action },
          diagnostics = {},
        },
      })
    end
  end,
})

---@param filter? vim.lsp.get_clients.Filter
---@return string[] kinds
function M.code_actions(filter)
  filter = filter or {}
  local ret, seen = {}, {}
  local function add(kinds)
    for _, kind in ipairs(kinds or {}) do
      if not seen[kind] then
        seen[kind] = true
        ret[#ret + 1] = kind
      end
    end
  end
  for _, client in ipairs(vim.lsp.get_clients(filter)) do
    add(vim.tbl_get(client, "server_capabilities", "codeActionProvider", "codeActionKinds"))
    for _, reg in ipairs(client.dynamic_capabilities:get("codeActionProvider", filter) or {}) do
      add(vim.tbl_get(reg, "registerOptions", "codeActionKinds"))
    end
  end
  return ret
end

---@class cipher.LspKey
---@field mode string|string[]
---@field lhs string
---@field rhs string|function
---@field has? string|string[] LSP methods, one of which an attached client must support
---@field enabled? fun(buf:number):boolean
---@field opts? vim.keymap.set.Opts

-- Each key becomes buffer-local once a client matching `filter` and `has`
-- attaches, or registers the capability later.
---@param filter vim.lsp.get_clients.Filter
---@param keys cipher.LspKey[]
function M.set_keys(filter, keys)
  for _, key in ipairs(keys) do
    local filters = {} ---@type vim.lsp.get_clients.Filter[]
    if key.has then
      local methods = type(key.has) == "string" and { key.has } or key.has --[[@as string[] ]]
      for _, method in ipairs(methods) do
        method = method:find("/") and method or ("textDocument/" .. method)
        filters[#filters + 1] = vim.tbl_extend("force", vim.deepcopy(filter), { method = method })
      end
    else
      filters[#filters + 1] = filter
    end

    for _, f in ipairs(filters) do
      local opts = vim.tbl_extend("force", {}, key.opts or {}, { lsp = f, enabled = key.enabled })
      Snacks.keymap.set(key.mode, key.lhs, key.rhs, opts)
    end
  end
end

-- nixvim's treesitter module sets these directly on FileType, so they count
-- as defaults an LSP may replace.
local defaults = {
  ["foldmethod=expr"] = true,
  ["foldexpr=v:lua.vim.treesitter.foldexpr()"] = true,
}

-- Sets a window option unless the user or a plugin changed it from the global value.
---@return boolean was_set
local function set_default(win, option, value)
  local l = vim.api.nvim_get_option_value(option, { scope = "local", win = win })
  local g = vim.api.nvim_get_option_value(option, { scope = "global" })
  defaults[("%s=%s"):format(option, value)] = true
  if l ~= g and not defaults[("%s=%s"):format(option, l)] then
    return false
  end
  vim.api.nvim_set_option_value(option, value, { scope = "local", win = win })
  return true
end

---@class cipher.LspOpts
---@field keys cipher.LspKey[]
---@field inlay_hints {enabled:boolean, exclude:string[]}
---@field codelens {enabled:boolean}
---@field folds {enabled:boolean}

---@param opts cipher.LspOpts
function M.setup(opts)
  require("cipher.format").register(M.formatter())
  M.set_keys({}, opts.keys)

  if opts.inlay_hints.enabled then
    Snacks.util.lsp.on({ method = "textDocument/inlayHint" }, function(buffer)
      if
        vim.api.nvim_buf_is_valid(buffer)
        and vim.bo[buffer].buftype == ""
        and not vim.tbl_contains(opts.inlay_hints.exclude, vim.bo[buffer].filetype)
      then
        vim.lsp.inlay_hint.enable(true, { bufnr = buffer })
      end
    end)
  end

  if opts.folds.enabled then
    Snacks.util.lsp.on({ method = "textDocument/foldingRange" }, function(buffer)
      for _, win in ipairs(vim.fn.win_findbuf(buffer)) do
        if set_default(win, "foldmethod", "expr") then
          set_default(win, "foldexpr", "v:lua.vim.lsp.foldexpr()")
        end
      end
    end)
  end

  if opts.codelens.enabled then
    Snacks.util.lsp.on({ method = "textDocument/codeLens" }, function(buffer)
      vim.lsp.codelens.enable(true, { bufnr = buffer })
    end)
  end
end

-- Shows the lines around where `method` resolves, in a float that closes on the next cursor move.
---@param method "textDocument/definition"|"textDocument/typeDefinition"
function M.peek(method)
  local client = vim.lsp.get_clients({ bufnr = 0, method = method })[1]
  if not client then
    return
  end
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  client:request(method, params, function(err, result)
    if err then
      return Snacks.notify.error(err.message)
    end
    local location = result and (result[1] or result)
    if not location or vim.tbl_isempty(location) then
      return Snacks.notify.info("Nothing found to peek at")
    end
    local range = location.range or location.targetRange
    local source = vim.uri_to_bufnr(location.uri or location.targetUri)
    vim.fn.bufload(source)
    local lines = vim.api.nvim_buf_get_lines(source, math.max(0, range.start.line - 5), range.start.line + 15, false)

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = vim.bo[source].filetype
    local win = vim.api.nvim_open_win(buf, false, {
      relative = "cursor",
      width = 80,
      height = #lines,
      row = 1,
      col = 0,
      style = "minimal",
      border = "rounded",
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "BufLeave" }, {
      once = true,
      callback = function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
      end,
    })
  end, 0)
end

return M
