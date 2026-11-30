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
    };

    luaConfig.pre = ''
      vim.treesitter.language.register("markdown", "octo")
    '';
  };

  # LazyVim's octo extra puts these on <leader>gp and <leader>gP, which hold
  # the Snacks GitHub pickers here. The <leader>gv group is in diffview.nix.
  keymaps = [
    (map "n" "<leader>gvp" "<cmd>Octo pr list<cr>" { desc = "Review Pull Request (Octo)"; })
    (map "n" "<leader>gvP" "<cmd>Octo pr search<cr>" { desc = "Search Pull Requests (Octo)"; })
  ];

  # A review's diff buffers are named octo://..., which gopls rejects with a
  # JSON RPC parse error on every request. octo marks its left buffer nofile
  # so that no language server attaches, but not its right one. This marks
  # both as octo names them, which is before their filetype is detected.
  autoGroups.cipher_octo_review_no_lsp.clear = true;

  autoCmd = [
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
  ];

  files."after/ftplugin/octo.lua".keymaps = [
    (map "i" "@" "@<C-x><C-o>" { buffer = true; })
    (map "i" "#" "#<C-x><C-o>" { buffer = true; })
  ];
}
