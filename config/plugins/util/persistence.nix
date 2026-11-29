{ keymap, ... }:
let
  inherit (keymap) map fn;

  persistence = ''require("persistence")'';
in
{
  plugins.persistence.enable = true;

  keymaps = [
    (map "n" "<leader>qs" (fn "${persistence}.load()") { desc = "Restore Session"; })
    (map "n" "<leader>qS" (fn "${persistence}.select()") { desc = "Select Session"; })
    (map "n" "<leader>ql" (fn "${persistence}.load({ last = true })") { desc = "Restore Last Session"; })
    (map "n" "<leader>qd" (fn "${persistence}.stop()") { desc = "Don't Save Current Session"; })
  ];
}
