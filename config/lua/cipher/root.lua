-- Port of lazyvim/util/root.lua.
local M = setmetatable({}, {
  __call = function(m, ...)
    return m.get(...)
  end,
})

---@alias cipher.RootFn fun(buf: number): (string|string[])
---@alias cipher.RootSpec string|string[]|cipher.RootFn

---@type cipher.RootSpec[]
M.spec = { "lsp", { ".git", "lua" }, "cwd" }

M.detectors = {}

---@type table<number, string>
M.cache = {}

local function norm(path)
  if path:sub(1, 1) == "~" then
    path = vim.uv.os_homedir():gsub("/$", "") .. path:sub(2)
  end
  path = path:gsub("/+", "/")
  return path:sub(-1) == "/" and #path > 1 and path:sub(1, -2) or path
end

local function spec()
  return type(vim.g.root_spec) == "table" and vim.g.root_spec or M.spec
end

function M.detectors.cwd()
  return { vim.uv.cwd() }
end

function M.detectors.lsp(buf)
  local bufpath = M.bufpath(buf)
  if not bufpath then
    return {}
  end
  local roots = {} ---@type string[]
  for _, client in pairs(vim.lsp.get_clients({ bufnr = buf })) do
    if not vim.tbl_contains(vim.g.root_lsp_ignore or {}, client.name) then
      for _, ws in pairs(client.config.workspace_folders or {}) do
        roots[#roots + 1] = vim.uri_to_fname(ws.uri)
      end
      if client.root_dir then
        roots[#roots + 1] = client.root_dir
      end
    end
  end
  return vim.tbl_filter(function(path)
    return bufpath:find(norm(path), 1, true) == 1
  end, roots)
end

---@param patterns string[]|string
function M.detectors.pattern(buf, patterns)
  patterns = type(patterns) == "string" and { patterns } or patterns
  local path = M.bufpath(buf) or vim.uv.cwd()
  local pattern = vim.fs.find(function(name)
    for _, p in ipairs(patterns) do
      if name == p then
        return true
      end
      if p:sub(1, 1) == "*" and name:find(vim.pesc(p:sub(2)) .. "$") then
        return true
      end
    end
    return false
  end, { path = path, upward = true })[1]
  return pattern and { vim.fs.dirname(pattern) } or {}
end

function M.bufpath(buf)
  return M.realpath(vim.api.nvim_buf_get_name(assert(buf)))
end

function M.cwd()
  return M.realpath(vim.uv.cwd()) or ""
end

function M.realpath(path)
  if path == "" or path == nil then
    return nil
  end
  return norm(vim.uv.fs_realpath(path) or path)
end

---@param s cipher.RootSpec
---@return cipher.RootFn
function M.resolve(s)
  if M.detectors[s] then
    return M.detectors[s]
  elseif type(s) == "function" then
    return s
  end
  return function(buf)
    return M.detectors.pattern(buf, s)
  end
end

---@param opts? { buf?: number, spec?: cipher.RootSpec[], all?: boolean }
---@return { spec: cipher.RootSpec, paths: string[] }[]
function M.detect(opts)
  opts = opts or {}
  opts.spec = opts.spec or spec()
  opts.buf = (opts.buf == nil or opts.buf == 0) and vim.api.nvim_get_current_buf() or opts.buf

  local ret = {}
  for _, s in ipairs(opts.spec) do
    local paths = M.resolve(s)(opts.buf) or {}
    paths = type(paths) == "table" and paths or { paths }
    local roots = {} ---@type string[]
    for _, p in ipairs(paths) do
      local pp = M.realpath(p)
      if pp and not vim.tbl_contains(roots, pp) then
        roots[#roots + 1] = pp
      end
    end
    table.sort(roots, function(a, b)
      return #a > #b
    end)
    if #roots > 0 then
      ret[#ret + 1] = { spec = s, paths = roots }
      if opts.all == false then
        break
      end
    end
  end
  return ret
end

function M.info()
  local roots = M.detect({ all = true })
  local lines = {} ---@type string[]
  local first = true
  for _, root in ipairs(roots) do
    for _, path in ipairs(root.paths) do
      lines[#lines + 1] = ("- [%s] `%s` **(%s)**"):format(
        first and "x" or " ",
        path,
        type(root.spec) == "table" and table.concat(root.spec, ", ") or tostring(root.spec)
      )
      first = false
    end
  end
  lines[#lines + 1] = "```lua"
  lines[#lines + 1] = "vim.g.root_spec = " .. vim.inspect(spec())
  lines[#lines + 1] = "```"
  Snacks.notify.info(lines, { title = "Cipher Roots" })
  return roots[1] and roots[1].paths[1] or vim.uv.cwd()
end

-- Tries, in order: LSP workspace folders and root_dir, the root pattern of
-- the buffer's file, then cwd.
---@param opts? { buf?: number }
---@return string
function M.get(opts)
  local buf = opts and opts.buf or vim.api.nvim_get_current_buf()
  local ret = M.cache[buf]
  if not ret then
    local roots = M.detect({ all = false, buf = buf })
    ret = roots[1] and roots[1].paths[1] or vim.uv.cwd()
    M.cache[buf] = ret
  end
  return ret
end

function M.git()
  local root = M.get()
  local git_root = vim.fs.find(".git", { path = root, upward = true })[1]
  return git_root and vim.fn.fnamemodify(git_root, ":h") or root
end

return M
