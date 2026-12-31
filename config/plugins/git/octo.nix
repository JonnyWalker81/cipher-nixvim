{ keymap, ... }:
let
  inherit (keymap) map;
in
{
  plugins.octo = {
    enable = true;

    lazyLoad.settings.cmd = "Octo";

    settings = {
      picker = "snacks";
      enable_builtin = true;

      # The status column measures a whole comment's height for every line it
      # draws, which on a long pull request costs hundreds of milliseconds per
      # cursor move. The sign column marks the same comment extents with signs.
      ui = {
        use_statuscolumn = false;
        use_signcolumn = true;
      };
    };

    luaConfig.pre = ''
      vim.treesitter.language.register("markdown", "octo")
    '';
  };

  # LazyVim's octo extra puts these on <leader>gp and <leader>gP, which hold
  # the Snacks GitHub pickers here. The <leader>gv group is in diffbandit.nix.
  keymaps = [
    (map "n" "<leader>gvp" "<cmd>Octo pr list<cr>" { desc = "Review Pull Request (Octo)"; })
    (map "n" "<leader>gvP" "<cmd>Octo pr search<cr>" { desc = "Search Pull Requests (Octo)"; })
  ];

  autoGroups = {
    cipher_octo_review_no_lsp.clear = true;
    cipher_octo_window.clear = true;
  };

  autoCmd = [
    # A review's diff buffers are named octo://..., which gopls rejects with a
    # JSON RPC parse error on every request. octo marks its left buffer nofile
    # so that no language server attaches, but not its right one. This marks
    # both as octo names them, which is before their filetype is detected.
    {
      group = "cipher_octo_review_no_lsp";
      event = "BufFilePost";
      pattern = "octo://*/review/*/file/*";
      callback.__raw = ''
        function(event)
          vim.bo[event.buf].buftype = "nofile"
        end
      '';
    }
    # octo turns line numbers off once, when it loads the buffer. Opened from a
    # picker, the buffer was previewed first, and Snacks resets a previewed
    # buffer's number options when it reaches a real window, so they come
    # back. Scheduled, to run after the Snacks reset on the same event.
    {
      group = "cipher_octo_window";
      event = "BufWinEnter";
      pattern = "octo://*";
      callback.__raw = ''
        function(event)
          local win = vim.api.nvim_get_current_win()
          vim.schedule(function()
            local shown = vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == event.buf
            if shown and vim.bo[event.buf].filetype == "octo" then
              local wo = vim.wo[win][0]
              wo.number, wo.relativenumber, wo.cursorline, wo.wrap = false, false, false, true
            end
          end)
        end
      '';
    }
  ];

  files."after/ftplugin/octo.lua".keymaps = [
    (map "i" "@" "@<C-x><C-o>" { buffer = true; })
    (map "i" "#" "#<C-x><C-o>" { buffer = true; })
  ];
}
