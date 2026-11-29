{ keymap, ... }:
let
  inherit (keymap) map;
in
{
  plugins.yazi.enable = true;

  keymaps = [
    (map "n" "<leader>fy" "<cmd>Yazi<cr>" { desc = "Yazi (current file)"; })
    (map "n" "<leader>fY" "<cmd>Yazi cwd<cr>" { desc = "Yazi (cwd)"; })
  ];
}
