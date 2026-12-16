{ keymap, lib, ... }:
let
  inherit (lib.nixvim) mkRaw;
  inherit (keymap) map fn;

  root = ''require("cipher.root")'';

  toggleList = getList: close: open: ''
    local success, err = pcall(${getList}.winid ~= 0 and vim.cmd.${close} or vim.cmd.${open})
    if not success and err then
      vim.notify(err, vim.log.levels.ERROR)
    end
  '';

  diagnosticGoto =
    count: severity:
    fn ''
      vim.diagnostic.jump({
        count = ${count} * vim.v.count1,
        severity = ${if severity == null then "nil" else "vim.diagnostic.severity.${severity}"},
        float = true,
      })
    '';

  lazyvim = [
    (map [ "n" "x" ] "j" "v:count == 0 ? 'gj' : 'j'" { desc = "Down"; expr = true; })
    (map [ "n" "x" ] "<Down>" "v:count == 0 ? 'gj' : 'j'" { desc = "Down"; expr = true; })
    (map [ "n" "x" ] "k" "v:count == 0 ? 'gk' : 'k'" { desc = "Up"; expr = true; })
    (map [ "n" "x" ] "<Up>" "v:count == 0 ? 'gk' : 'k'" { desc = "Up"; expr = true; })

    (map "n" "<C-h>" "<C-w>h" { desc = "Go to Left Window"; })
    (map "n" "<C-j>" "<C-w>j" { desc = "Go to Lower Window"; })
    (map "n" "<C-k>" "<C-w>k" { desc = "Go to Upper Window"; })
    (map "n" "<C-l>" "<C-w>l" { desc = "Go to Right Window"; })

    (map "n" "<C-Up>" "<cmd>resize +2<cr>" { desc = "Increase Window Height"; })
    (map "n" "<C-Down>" "<cmd>resize -2<cr>" { desc = "Decrease Window Height"; })
    (map "n" "<C-Left>" "<cmd>vertical resize -2<cr>" { desc = "Decrease Window Width"; })
    (map "n" "<C-Right>" "<cmd>vertical resize +2<cr>" { desc = "Increase Window Width"; })

    (map "n" "<A-j>" "<cmd>execute 'move .+' . v:count1<cr>==" { desc = "Move Down"; })
    (map "n" "<A-k>" "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==" { desc = "Move Up"; })
    (map "i" "<A-j>" "<esc><cmd>m .+1<cr>==gi" { desc = "Move Down"; })
    (map "i" "<A-k>" "<esc><cmd>m .-2<cr>==gi" { desc = "Move Up"; })
    (map "v" "<A-j>" ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv" { desc = "Move Down"; })
    (map "v" "<A-k>" ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv" { desc = "Move Up"; })

    (map "n" "<leader>`" "<cmd>e #<cr>" { desc = "Switch to Other Buffer"; })
    (map "n" "<leader>bd" (fn "Snacks.bufdelete()") { desc = "Delete Buffer"; })
    (map "n" "<leader>bo" (fn "Snacks.bufdelete.other()") { desc = "Delete Other Buffers"; })
    (map "n" "<leader>bi" (fn "Snacks.bufdelete.invisible()") { desc = "Delete Invisible Buffers"; })
    (map "n" "<leader>bD" "<cmd>:bd<cr>" { desc = "Delete Buffer and Window"; })

    # LazyVim also stops the active snippet here. Its mini.snippets extra, the
    # engine this config uses, turns that step into a no-op on purpose.
    # In Normal mode it also clears multicursors: their own key, <C-l>, is
    # Rex's "focus pane right" (users/rex/init.lua), so it never gets here.
    # Insert-mode <esc> keeps them, so leaving Insert doesn't drop them.
    (map [ "i" "n" "s" ] "<esc>" (fn ''
      vim.cmd("noh")
      if vim.fn.mode() == "n" then
        local ns = vim.api.nvim_create_namespace("nvim.multicursor")
        vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
      end
      return "<esc>"
    '') {
      desc = "Escape, Clear hlsearch and multicursors";
      expr = true;
    })

    (map "n" "<leader>ur" "<Cmd>nohlsearch<Bar>diffupdate<Bar>normal! <C-L><CR>" {
      desc = "Redraw / Clear hlsearch / Diff Update";
    })

    (map "n" "n" "'Nn'[v:searchforward].'zv'" { desc = "Next Search Result"; expr = true; })
    (map "x" "n" "'Nn'[v:searchforward]" { desc = "Next Search Result"; expr = true; })
    (map "o" "n" "'Nn'[v:searchforward]" { desc = "Next Search Result"; expr = true; })
    (map "n" "N" "'nN'[v:searchforward].'zv'" { desc = "Prev Search Result"; expr = true; })
    (map "x" "N" "'nN'[v:searchforward]" { desc = "Prev Search Result"; expr = true; })
    (map "o" "N" "'nN'[v:searchforward]" { desc = "Prev Search Result"; expr = true; })

    (map "i" "," ",<c-g>u" { })
    (map "i" "." ".<c-g>u" { })
    (map "i" ";" ";<c-g>u" { })

    (map [ "i" "x" "n" "s" ] "<C-s>" "<cmd>w<cr><esc>" { desc = "Save File"; })

    (map "n" "<leader>K" "<cmd>norm! K<cr>" { desc = "Keywordprg"; })

    (map "x" "<" "<gv" { })
    (map "x" ">" ">gv" { })

    (map "n" "gco" "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>" { desc = "Add Comment Below"; })
    (map "n" "gcO" "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>" { desc = "Add Comment Above"; })

    (map "n" "<leader>fn" "<cmd>enew<cr>" { desc = "New File"; })

    (map "n" "<leader>xl" (fn (toggleList "vim.fn.getloclist(0, { winid = 0 })" "lclose" "lopen")) {
      desc = "Location List";
    })
    (map "n" "<leader>xq" (fn (toggleList "vim.fn.getqflist({ winid = 0 })" "cclose" "copen")) {
      desc = "Quickfix List";
    })

    (map [ "n" "x" ] "<leader>cf" (fn ''require("cipher.format").format({ force = true })'') { desc = "Format"; })

    (map "n" "<leader>cd" (mkRaw "vim.diagnostic.open_float") { desc = "Line Diagnostics"; })
    (map "n" "]d" (diagnosticGoto "1" null) { desc = "Next Diagnostic"; })
    (map "n" "[d" (diagnosticGoto "-1" null) { desc = "Prev Diagnostic"; })
    (map "n" "]e" (diagnosticGoto "1" "ERROR") { desc = "Next Error"; })
    (map "n" "[e" (diagnosticGoto "-1" "ERROR") { desc = "Prev Error"; })
    (map "n" "]w" (diagnosticGoto "1" "WARN") { desc = "Next Warning"; })
    (map "n" "[w" (diagnosticGoto "-1" "WARN") { desc = "Prev Warning"; })

    (map "n" "<leader>gz" (fn "Snacks.lazygit({ cwd = ${root}.git() })") { desc = "Lazygit (Root Dir)"; })
    (map "n" "<leader>gG" (fn "Snacks.lazygit()") { desc = "Lazygit (cwd)"; })
    (map "n" "<leader>gL" (fn "Snacks.picker.git_log()") { desc = "Git Log (cwd)"; })
    (map "n" "<leader>gb" (fn "Snacks.picker.git_log_line()") { desc = "Git Blame Line"; })
    (map "n" "<leader>gf" (fn "Snacks.picker.git_log_file()") { desc = "Git Current File History"; })
    (map "n" "<leader>gl" (fn "Snacks.picker.git_log({ cwd = ${root}.git() })") { desc = "Git Log"; })
    (map [ "n" "x" ] "<leader>gB" (fn "Snacks.gitbrowse()") { desc = "Git Browse (open)"; })
    (map [ "n" "x" ] "<leader>gY"
      (fn ''Snacks.gitbrowse({ open = function(url) vim.fn.setreg("+", url) end, notify = false })'')
      { desc = "Git Browse (copy)"; }
    )

    (map "n" "<leader>qq" "<cmd>qa<cr>" { desc = "Quit All"; })

    (map "n" "<leader>ui" (mkRaw "vim.show_pos") { desc = "Inspect Pos"; })
    (map "n" "<leader>uI" (fn ''vim.treesitter.inspect_tree() vim.api.nvim_input("I")'') {
      desc = "Inspect Tree";
    })

    (map "n" "<leader>fT" (fn "Snacks.terminal()") { desc = "Terminal (cwd)"; })
    (map "n" "<leader>ft" (fn "Snacks.terminal(nil, { cwd = ${root}.get() })") { desc = "Terminal (Root Dir)"; })
    (map [ "n" "t" ] "<c-/>" (fn "Snacks.terminal.focus(nil, { cwd = ${root}.get() })") {
      desc = "Terminal (Root Dir)";
    })
    (map [ "n" "t" ] "<c-_>" (fn "Snacks.terminal.focus(nil, { cwd = ${root}.get() })") {
      desc = "which_key_ignore";
    })

    (map "n" "<leader>-" "<C-W>s" { desc = "Split Window Below"; })
    (map "n" "<leader>|" "<C-W>v" { desc = "Split Window Right"; })
    (map "n" "<leader>wd" "<C-W>c" { desc = "Delete Window"; })

    (map "n" "<leader><tab>l" "<cmd>tablast<cr>" { desc = "Last Tab"; })
    (map "n" "<leader><tab>o" "<cmd>tabonly<cr>" { desc = "Close Other Tabs"; })
    (map "n" "<leader><tab>f" "<cmd>tabfirst<cr>" { desc = "First Tab"; })
    (map "n" "<leader><tab><tab>" "<cmd>tabnew<cr>" { desc = "New Tab"; })
    (map "n" "<leader><tab>]" "<cmd>tabnext<cr>" { desc = "Next Tab"; })
    (map "n" "<leader><tab>d" "<cmd>tabclose<cr>" { desc = "Close Tab"; })
    (map "n" "<leader><tab>[" "<cmd>tabprevious<cr>" { desc = "Previous Tab"; })
  ];

  toggle = keys: expr: { inherit keys expr; };

  toggles = [
    (toggle "<leader>uf" ''require("cipher.format").snacks_toggle()'')
    (toggle "<leader>uF" ''require("cipher.format").snacks_toggle(true)'')
    (toggle "<leader>us" ''Snacks.toggle.option("spell", { name = "Spelling" })'')
    (toggle "<leader>uw" ''Snacks.toggle.option("wrap", { name = "Wrap" })'')
    (toggle "<leader>uL" ''Snacks.toggle.option("relativenumber", { name = "Relative Number" })'')
    (toggle "<leader>ud" "Snacks.toggle.diagnostics()")
    (toggle "<leader>ul" "Snacks.toggle.line_number()")
    (toggle "<leader>uc" ''
      Snacks.toggle.option("conceallevel", {
        off = 0,
        on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2,
        name = "Conceal Level",
      })'')
    (toggle "<leader>uA" ''
      Snacks.toggle.option("showtabline", {
        off = 0,
        on = vim.o.showtabline > 0 and vim.o.showtabline or 2,
        name = "Tabline",
      })'')
    (toggle "<leader>uT" "Snacks.toggle.treesitter()")
    (toggle "<leader>ub" ''Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" })'')
    (toggle "<leader>uD" "Snacks.toggle.dim()")
    (toggle "<leader>ua" "Snacks.toggle.animate()")
    (toggle "<leader>ug" "Snacks.toggle.indent()")
    (toggle "<leader>uS" "Snacks.toggle.scroll()")
    (toggle "<leader>dpp" "Snacks.toggle.profiler()")
    (toggle "<leader>dph" "Snacks.toggle.profiler_highlights()")
    (toggle "<leader>uh" "Snacks.toggle.inlay_hints()")
    (toggle [ "<leader>wm" "<leader>uZ" ] "Snacks.toggle.zoom()")
    (toggle "<leader>uz" "Snacks.toggle.zen()")
    (toggle "<leader>up" ''
      Snacks.toggle({
        name = "Mini Pairs",
        get = function()
          return not vim.g.minipairs_disable
        end,
        set = function(state)
          vim.g.minipairs_disable = not state
        end,
      })'')
    (toggle "<leader>uG" ''
      Snacks.toggle({
        name = "Git Signs",
        get = function()
          return require("gitsigns.config").config.signcolumn
        end,
        set = function(state)
          require("gitsigns").toggle_signs(state)
        end,
      })'')
    (toggle "<leader>ut" ''
      Snacks.toggle({
        name = "Treesitter Context",
        get = function()
          return require("treesitter-context").enabled()
        end,
        set = function(state)
          require("treesitter-context")[state and "enable" or "disable"]()
        end,
      })'')
  ];

  toggleLua =
    { keys, expr }: expr + lib.concatMapStrings (key: '':map("${key}")'') (lib.toList keys);

  own = [
    # Built-in multicursor (Neovim 0.14, :help multicursor): a cursor on every
    # match of the word under the cursor, or of the selected text. Visual `*`
    # is Neovim's default mapping that searches the selection, hence remap.
    # Edit as usual afterwards; <esc> in Normal mode clears the cursors.
    (map "n" "<leader>m" "zq*" { desc = "Multicursor: every match of word"; })
    (map "x" "<leader>m" "*zqgn" {
      desc = "Multicursor: every match of selection";
      remap = true;
    })

    (map "n" "<A-Up>" "<cmd>m .-2<cr>==" { desc = "Move line up"; })
    (map "v" "<A-Up>" ":m '<-2<cr>gv=gv" { desc = "Move line up"; })
    (map "n" "<A-Down>" "<cmd>m .+1<cr>==" { desc = "Move line down"; })
    (map "v" "<A-Down>" ":m '>+1<cr>gv=gv" { desc = "Move line down"; })

    (map "i" "<C-a>" "<cmd>norm! ggVG<cr>" { desc = "Select all lines in buffer"; })
    (map "n" "J" "mzJ`z" { desc = "Join lines and keep the cursor in place"; })

    (map "n" "<leader>uW" "<cmd>set list!<cr>" { desc = "Toggle Whitespace Display"; })
    (map "n" "gl" (fn ''vim.diagnostic.open_float(nil, { focus = false, scope = "line" })'') {
      desc = "Line Diagnostics";
    })

    (map "n" "<leader>wv" "<cmd>vsplit<cr>" { desc = "Vertical split"; })
    (map "n" "<leader>ws" "<cmd>split<cr>" { desc = "Horizontal split"; })
    (map "n" "<leader>wc" "<cmd>close<cr>" { desc = "Close window"; })
    (map "n" "<leader>ww" "<C-w>w" { desc = "Move to next window"; })
  ];
in
{
  keymaps = lazyvim ++ own;

  # Post, because the toggles need Snacks to be loaded.
  extraConfigLuaPost = lib.concatMapStringsSep "\n" toggleLua toggles;

  # LazyVim scopes this one with `ft = "lua"`, so it is buffer-local to Lua buffers.
  files."after/ftplugin/lua.lua".keymaps = [
    (map [ "n" "x" ] "<localleader>r" (fn "Snacks.debug.run()") {
      desc = "Run Lua";
      buffer = true;
    })
  ];
}
