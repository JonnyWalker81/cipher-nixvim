{ keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  plugins.snacks.settings.scratch = {
    enabled = true;
    autosave = true;
  };

  keymaps = [
    (map "n" "<leader>." (fn "Snacks.scratch()") { desc = "Toggle Scratch Buffer"; })
    (map "n" "<leader>S" (fn "Snacks.scratch.select()") { desc = "Select Scratch Buffer"; })
    (map "n" "<leader>sr" "<cmd>w | term go run %<cr>" { desc = "Run Go file in a terminal"; })
  ];
}
