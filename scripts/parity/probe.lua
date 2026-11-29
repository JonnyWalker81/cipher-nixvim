local dir = assert(vim.env.PARITY_DIR, "PARITY_DIR")
local work = assert(vim.env.PARITY_WORK, "PARITY_WORK")
local out = assert(vim.env.PARITY_OUT, "PARITY_OUT")

local results = {}

local function record(kind, name, status, detail)
  results[#results + 1] = { kind, name, status, (tostring(detail or "")):gsub("[\t\n]", " ") }
end

local function check(kind, name, ok, detail)
  record(kind, name, ok and "PASS" or "FAIL", detail)
end

local function read_tsv(path)
  local rows, header = {}, nil
  for line in io.lines(path) do
    local cells = vim.split(line, "\t", { plain = true })
    if not header then
      header = cells
    else
      local row = {}
      for i, name in ipairs(header) do
        row[name] = cells[i] or ""
      end
      rows[#rows + 1] = row
    end
  end
  return rows
end

local function keycode(lhs)
  local leader = vim.g.mapleader or "\\"
  local localleader = vim.g.maplocalleader or "\\"
  lhs = lhs:gsub("<[lL]eader>", function()
    return leader
  end)
  lhs = lhs:gsub("<[lL]ocal[lL]eader>", function()
    return localleader
  end)
  return vim.keycode(lhs)
end

local function keyset(maps)
  local set = {}
  for _, m in ipairs(maps) do
    set[vim.keycode(m.lhs)] = m
  end
  return set
end

local function global_maps(mode)
  return keyset(vim.api.nvim_get_keymap(mode))
end

local function buffer_maps(buf, mode)
  return keyset(vim.api.nvim_buf_get_keymap(buf, mode))
end

local function edit(path)
  vim.cmd.edit(vim.fn.fnameescape(path))
  return vim.api.nvim_get_current_buf()
end

local function wait_for_client(buf, name, ms)
  local found
  vim.wait(ms, function()
    for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
      if c.name == name and c.initialized then
        found = c
        return true
      end
    end
    return false
  end, 200)
  return found
end

local function supports(buf, has)
  if has == "" then
    return true
  end
  local method = has:find("/", 1, true) and has or ("textDocument/" .. has)
  for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
    if c:supports_method(method, buf) then
      return true
    end
  end
  return false
end

local OPTIONS = {
  autowrite = true,
  completeopt = "menu,menuone,noselect",
  conceallevel = 2,
  confirm = true,
  cursorline = true,
  expandtab = true,
  foldlevel = 99,
  foldtext = "",
  formatoptions = "jcroqlnt",
  grepformat = "%f:%l:%c:%m",
  grepprg = "rg --vimgrep",
  ignorecase = true,
  inccommand = "nosplit",
  jumpoptions = "view",
  laststatus = 3,
  linebreak = true,
  list = true,
  mouse = "a",
  number = true,
  pumblend = 10,
  pumheight = 10,
  relativenumber = true,
  ruler = false,
  scrolloff = 4,
  shiftround = true,
  shiftwidth = 2,
  showmode = false,
  sidescrolloff = 8,
  signcolumn = "yes",
  smartcase = true,
  smartindent = true,
  smoothscroll = true,
  splitbelow = true,
  splitkeep = "screen",
  splitright = true,
  tabstop = 2,
  termguicolors = true,
  timeoutlen = 300,
  undofile = true,
  undolevels = 10000,
  updatetime = 200,
  virtualedit = "block",
  wildmode = "longest:full,full",
  wrap = false,
}

local MODULES_PRESENT = {
  "snacks",
  "which-key",
  "flash",
  "trouble",
  "todo-comments",
  "conform",
  "lint",
  "lualine",
  "bufferline",
  "gitsigns",
  "mini.ai",
  "mini.pairs",
  "ts-comments",
  "persistence",
  "grug-far",
  "claudecode",
  "cipher.root",
  "cipher.format",
}

local MODULES_ABSENT = {
  "telescope",
  "fzf-lua",
  "dressing",
  "ufo",
  "statuscol",
  "spectre",
  "toggleterm",
  "avante",
  "noice",
  "tiny-inline-diagnostic",
}

local AUGROUPS = {
  "checktime",
  "highlight_yank",
  "resize_splits",
  "last_loc",
  "close_with_q",
  "man_unlisted",
  "wrap_spell",
  "json_conceal",
  "auto_create_dir",
}

local function check_options()
  for name, want in pairs(OPTIONS) do
    local got = vim.api.nvim_get_option_value(name, { scope = "global" })
    check("option", name, got == want, ("want %s got %s"):format(vim.inspect(want), vim.inspect(got)))
  end
  check("global", "mapleader", vim.g.mapleader == " ", vim.inspect(vim.g.mapleader))
  check("global", "maplocalleader", vim.g.maplocalleader == "\\", vim.inspect(vim.g.maplocalleader))
  check("global", "autoformat", vim.g.autoformat == true, vim.inspect(vim.g.autoformat))
  local formatexpr = vim.api.nvim_get_option_value("formatexpr", { scope = "global" })
  check("option", "formatexpr", formatexpr:find("cipher.format", 1, true) ~= nil, formatexpr)
end

local function check_modules()
  for _, name in ipairs(MODULES_PRESENT) do
    local ok, err = pcall(require, name)
    check("module-present", name, ok, ok and "" or err)
  end
  for _, name in ipairs(MODULES_ABSENT) do
    check("module-absent", name, not pcall(require, name), "still loadable")
  end
  check("module-absent", "undotree", vim.fn.exists(":UndotreeToggle") == 0, "command still defined")
  check("module-absent", "mini.basics", _G.MiniBasics == nil, "still set up")
  check("module-absent", "mini.bracketed", _G.MiniBracketed == nil, "still set up")
  check("module-present", "mini.pairs is set up", _G.MiniPairs ~= nil, "loadable but setup() never ran")
end

local DESCRIPTIONS = {
  { "n", "<leader>sr", "Replace" },
  { "n", "<leader>ff", "Find Files" },
  { "n", "<leader>e", "Explorer" },
  { "n", "<leader>gg", "Neogit" },
  { "n", "<leader>gz", "Lazygit" },
  { "n", "<leader>sd", "Grep (File Dir)" },
  { "n", "<leader>fd", "Find Files (File Dir)" },
  { "n", "<leader>xd", "Diagnostics" },
  { "n", "<leader>bb", "Buffers" },
  { "n", "<leader>qs", "Session" },
  { "n", "<leader>ac", "Claude" },
}

-- Presence alone passes when another plugin already sits on LazyVim's key.
local function check_descriptions()
  for _, want in ipairs(DESCRIPTIONS) do
    local mode, lhs, text = want[1], want[2], want[3]
    local m = global_maps(mode)[keycode(lhs)]
    local desc = m and m.desc or ""
    check("key-owner", mode .. " " .. lhs, desc:find(text, 1, true) ~= nil, ("want desc containing %q, got %q"):format(text, desc))
  end
  for _, lhs in ipairs({ "<leader>cc", "<leader>cR", "<leader>cp" }) do
    local m = global_maps("n")[keycode(lhs)]
    check("key-owner", "n " .. lhs .. " is not a global map", m == nil, m and (m.desc or m.rhs) or "")
  end

  pcall(require, "supermaven-nvim")
  vim.wait(300)
  local cw = global_maps("i")[vim.keycode("<C-w>")]
  check("key-owner", "i <C-w> stays delete-word", cw == nil or cw.rhs == "<C-G>u<C-W>", cw and (cw.desc or cw.rhs) or "")
end

local function check_global_keys(spec, excluded)
  local cache = {}
  for _, row in ipairs(spec) do
    if row.scope == "global" then
      local id = row.mode .. " " .. row.lhs
      if excluded[id] then
        record("key", id, "EXCLUDED", excluded[id])
      else
        cache[row.mode] = cache[row.mode] or global_maps(row.mode)
        check("key", id, cache[row.mode][keycode(row.lhs)] ~= nil, row.desc .. " (" .. row.source .. ")")
      end
    end
  end
  check_descriptions()
end

local function check_lsp_keys(spec, excluded, buf)
  local cache = {}
  for _, row in ipairs(spec) do
    if row.scope == "lsp" then
      local id = row.mode .. " " .. row.lhs
      if excluded[id] then
        record("lsp-key", id, "EXCLUDED", excluded[id])
      elseif not supports(buf, row.has) then
        cache[row.mode] = cache[row.mode] or buffer_maps(buf, row.mode)
        local absent = cache[row.mode][keycode(row.lhs)] == nil and global_maps(row.mode)[keycode(row.lhs)] == nil
        check("lsp-key", id .. " absent without " .. row.has, absent, "mapped although no attached client supports it")
      else
        cache[row.mode] = cache[row.mode] or buffer_maps(buf, row.mode)
        local mapped = cache[row.mode][keycode(row.lhs)] ~= nil
        if row.has == "" then
          mapped = mapped or global_maps(row.mode)[keycode(row.lhs)] ~= nil
        end
        check("lsp-key", id, mapped, row.desc)
      end
    end
  end
end

local function check_autocmds()
  for _, name in ipairs(AUGROUPS) do
    local ok, cmds = pcall(vim.api.nvim_get_autocmds, { group = "cipher_" .. name })
    check("augroup", "cipher_" .. name, ok and #cmds > 0, ok and "empty" or "missing")
  end

  local nested = work .. "/made/by/save/file.lua"
  edit(nested)
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "return 1" })
  local ok, err = pcall(vim.cmd.write)
  check("behavior", "save creates missing parent dirs", ok and vim.uv.fs_stat(nested) ~= nil, err)
  for _, mode in ipairs({ "n", "x" }) do
    check("behavior", mode .. " <localleader>r runs Lua in Lua buffers", buffer_maps(0, mode)[keycode("<localleader>r")] ~= nil, "")
  end

  vim.cmd.help("help")
  vim.wait(300)
  check("behavior", "q closes help", buffer_maps(0, "n")["q"] ~= nil, "no buffer-local q in help")
  vim.cmd.close()
end

local function check_format(buf, path)
  local format = require("cipher.format")
  local messy = { "package main", "", "func  main( ){ }" }

  local function save_messy()
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, messy)
    vim.cmd.write()
    return table.concat(vim.fn.readfile(path), "\n")
  end

  check("behavior", "format.enabled defaults on", format.enabled(buf) == true, "")
  local formatted = save_messy()
  check("behavior", "save formats when autoformat is on", formatted:find("func main() {", 1, true) ~= nil, formatted)

  vim.b[buf].autoformat = false
  check("behavior", "format.enabled honors vim.b.autoformat", format.enabled(buf) == false, "")
  local untouched = save_messy()
  check("behavior", "save leaves file alone when buffer autoformat is off", untouched:find("func  main( ){ }", 1, true) ~= nil, untouched)

  vim.b[buf].autoformat = nil
  vim.g.autoformat = false
  check("behavior", "format.enabled honors vim.g.autoformat", format.enabled(buf) == false, "")
  vim.g.autoformat = true
  save_messy()
end

local function check_lsp(spec, excluded)
  local main = work .. "/proj/main.go"
  local buf = edit(main)
  local gopls = wait_for_client(buf, "gopls", 45000)
  if not gopls then
    record("lsp", "gopls attaches", "INCONCLUSIVE", "gopls did not attach within 45s, LSP rows not checked")
    return
  end
  record("lsp", "gopls attaches", "PASS", "")
  vim.wait(1500)

  check_lsp_keys(spec, excluded, buf)

  local root = require("cipher.root").get()
  local want = vim.uv.fs_realpath(work .. "/proj")
  check("behavior", "root.get finds the project", vim.uv.fs_realpath(root or "") == want, ("want %s got %s"):format(want, tostring(root)))

  check("behavior", "inlay hints on by default", vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), "")
  local toggle = global_maps("n")[keycode("<leader>uh")]
  if toggle and toggle.callback then
    local ok, err = pcall(toggle.callback)
    check("behavior", "<leader>uh runs without error", ok, err)
    check("behavior", "<leader>uh flips inlay hints", ok and not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), "")
    pcall(toggle.callback)
  else
    check("behavior", "<leader>uh runs without error", false, "no Lua callback on the mapping")
  end

  check("behavior", "LSP buffer folds by expression", vim.wo.foldmethod == "expr", vim.wo.foldmethod)
  check_format(buf, main)

  local nested = edit(work .. "/proj/svc/main.go")
  local nested_client = wait_for_client(nested, "gopls", 30000)
  local svc = vim.uv.fs_realpath(work .. "/proj/svc")
  if nested_client and vim.uv.fs_realpath(nested_client.root_dir or "") == svc then
    local nested_root = require("cipher.root").get({ buf = nested })
    check("behavior", "root.get prefers the repo root over a nested LSP workspace", vim.uv.fs_realpath(nested_root or "") == want, ("want %s got %s"):format(want, tostring(nested_root)))
  else
    record("behavior", "root.get prefers the repo root over a nested LSP workspace", "INCONCLUSIVE", "gopls did not root itself at the nested module")
  end

  local notes = edit(work .. "/proj/notes.txt")
  local typos = wait_for_client(notes, "typos_lsp", 15000)
  if not typos then
    record("lsp", "capability gating", "INCONCLUSIVE", "typos_lsp did not attach")
    return
  end
  vim.wait(500)
  check("lsp", "rename key absent when no client can rename", supports(notes, "rename") or buffer_maps(notes, "n")[keycode("<leader>cr")] == nil, "<leader>cr mapped without rename support")
  check("lsp", "code action key present when a client offers it", not supports(notes, "codeAction") or buffer_maps(notes, "n")[keycode("<leader>ca")] ~= nil, "")
end

local function check_misc()
  local diag = vim.diagnostic.config()
  check("diagnostic", "severity_sort", diag.severity_sort == true, vim.inspect(diag.severity_sort))
  check("diagnostic", "virtual_text on", diag.virtual_text ~= false and diag.virtual_text ~= nil, vim.inspect(diag.virtual_text))
  check("diagnostic", "sign icons set", type(diag.signs) == "table" and type(diag.signs.text) == "table", vim.inspect(diag.signs))

  local ok, cfg = pcall(require, "blink.cmp.config")
  local tab = ok and cfg.keymap and (cfg.keymap["<Tab>"] or cfg.keymap["<tab>"])
  check("completion", "blink Tab chain configured", type(tab) == "table" and #tab >= 2, vim.inspect(tab))
end

local function check_messages()
  local messages = vim.fn.execute("messages")
  local bad = messages:match("E%d+:[^\n]*") or messages:match("[^\n]*stack traceback[^\n]*") or messages:match("[^\n]*Error[^\n]*")
  check("startup", "no errors in :messages", bad == nil, bad)
end

local function run()
  local excluded = {}
  for _, row in ipairs(read_tsv(dir .. "/exclusions.tsv")) do
    excluded[row.mode .. " " .. row.lhs] = row.reason
  end
  local spec = read_tsv(dir .. "/lazyvim-keys.tsv")

  check_options()
  check_modules()
  check_global_keys(spec, excluded)
  check_misc()
  check_autocmds()
  check_lsp(spec, excluded)
  check_messages()
end

local function finish()
  local counts = { PASS = 0, FAIL = 0, INCONCLUSIVE = 0, EXCLUDED = 0 }
  local lines = { "kind\tname\tstatus\tdetail" }
  for _, r in ipairs(results) do
    counts[r[3]] = counts[r[3]] + 1
    lines[#lines + 1] = table.concat(r, "\t")
  end
  vim.fn.writefile(lines, out)
  io.stdout:write(("PARITY pass=%d fail=%d inconclusive=%d excluded=%d\n"):format(counts.PASS, counts.FAIL, counts.INCONCLUSIVE, counts.EXCLUDED))
  vim.cmd(counts.FAIL + counts.INCONCLUSIVE == 0 and "qa!" or "cquit!")
end

vim.defer_fn(function()
  local ok, err = xpcall(run, debug.traceback)
  if not ok then
    record("probe", "probe ran to completion", "FAIL", err)
  end
  finish()
end, 2000)
