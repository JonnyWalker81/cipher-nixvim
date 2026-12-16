{ pkgs, ... }:
{
  luaLoader.enable = true;

  globals = {
    mapleader = " ";
    maplocalleader = "\\";
    autoformat = true;
    markdown_recommended_style = 0;
    # LazyVim tries the LSP workspace first. In a monorepo that is the subpackage
    # holding the nearest go.mod or tsconfig, not the repository.
    root_spec = [
      [ ".git" ]
      "lsp"
      "cwd"
    ];
    root_lsp_ignore = [ "copilot" ];
  };

  clipboard = {
    register = "unnamedplus";
    providers = {
      wl-copy.enable = pkgs.stdenv.hostPlatform.isLinux;
      xclip.enable = pkgs.stdenv.hostPlatform.isLinux;
    };
  };

  opts = {
    autowrite = true;
    # Reload files changed outside Neovim (an agent in another Rex pane);
    # cipher_checktime in autocmd.nix triggers the check.
    autoread = true;
    completeopt = "menu,menuone,noselect";
    conceallevel = 2;
    confirm = true;
    cursorline = true;
    expandtab = true;
    fillchars = {
      foldopen = "";
      foldclose = "";
      fold = " ";
      foldsep = " ";
      diff = "╱";
      eob = " ";
    };
    foldlevel = 99;
    foldmethod = "indent";
    foldtext = "";
    formatexpr = "v:lua.require'cipher.format'.formatexpr()";
    formatoptions = "jcroqlnt";
    grepformat = "%f:%l:%c:%m";
    grepprg = "rg --vimgrep";
    ignorecase = true;
    inccommand = "nosplit";
    jumpoptions = "view";
    laststatus = 3;
    linebreak = true;
    list = true;
    mouse = "a";
    number = true;
    pumblend = 10;
    pumheight = 10;
    relativenumber = true;
    ruler = false;
    scrolloff = 4;
    sessionoptions = [
      "buffers"
      "curdir"
      "tabpages"
      "winsize"
      "help"
      "globals"
      "skiprtp"
      "folds"
    ];
    shiftround = true;
    shiftwidth = 2;
    showmode = false;
    sidescrolloff = 8;
    signcolumn = "yes";
    smartcase = true;
    smartindent = true;
    smoothscroll = true;
    spelllang = [ "en" ];
    splitbelow = true;
    splitkeep = "screen";
    splitright = true;
    tabstop = 2;
    termguicolors = true;
    timeoutlen = 300;
    undofile = true;
    undolevels = 10000;
    updatetime = 200;
    virtualedit = "block";
    wildmode = "longest:full,full";
    winminwidth = 5;
    wrap = false;

    # Not set by LazyVim.
    backup = false;
    breakindent = true;
    cmdheight = 2;
    fileencoding = "utf-8";
    listchars = "tab:» ,trail:·,nbsp:␣,extends:›,precedes:‹";
    softtabstop = 2;
    swapfile = false;

    # Auto-load project-local .nvim.lua / .nvimrc / .exrc when trusted.
    # Use `:trust` on first encounter — see `:help 'exrc'`. The
    # `cipher_project_local` autocmd in autocmd.nix is the trust-free fallback.
    exrc = true;
  };

  extraConfigLua = ''
    vim.opt.shortmess:append({ W = true, I = true, c = true, C = true })

    if vim.g.neovide then
      local g = vim.g
      g.neovide_fullscreen = false
      g.neovide_hide_mouse_when_typing = false
      g.neovide_refresh_rate = 165
      g.neovide_cursor_vfx_mode = "ripple"
      g.neovide_cursor_animate_command_line = true
      g.neovide_cursor_animate_in_insert_mode = true
      g.neovide_cursor_vfx_particle_lifetime = 5.0
      g.neovide_cursor_vfx_particle_density = 14.0
      g.neovide_cursor_vfx_particle_speed = 12.0
      g.neovide_transparency = 0.8
      vim.o.guifont = "MonoLisa Trial:Medium:h16"
    end
  '';
}
