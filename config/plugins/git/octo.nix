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

  files."after/ftplugin/octo.lua".keymaps = [
    (map "i" "@" "@<C-x><C-o>" { buffer = true; })
    (map "i" "#" "#<C-x><C-o>" { buffer = true; })
  ];
}
