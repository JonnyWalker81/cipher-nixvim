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
    (map "n" "<leader>dps" (fn "Snacks.profiler.scratch()") { desc = "Profiler Scratch Buffer"; })
  ];
}
