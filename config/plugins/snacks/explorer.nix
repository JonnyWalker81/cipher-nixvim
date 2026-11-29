{ keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  keymaps = [
    (map "n" "<leader>fe" (fn ''Snacks.explorer({ cwd = require("cipher.root").get() })'') {
      desc = "Explorer Snacks (root dir)";
    })
    (map "n" "<leader>fE" (fn "Snacks.explorer()") { desc = "Explorer Snacks (cwd)"; })
    (map "n" "<leader>e" "<leader>fe" { desc = "Explorer Snacks (root dir)"; remap = true; })
    (map "n" "<leader>E" "<leader>fE" { desc = "Explorer Snacks (cwd)"; remap = true; })
  ];
}
