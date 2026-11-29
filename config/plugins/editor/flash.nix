{ keymap, ... }:
let
  inherit (keymap) map fn;

  flash = ''require("flash")'';
in
{
  plugins.flash = {
    enable = true;
    settings.labels = "rsthnaio";
  };

  keymaps = [
    (map [ "n" "x" "o" ] "s" (fn "${flash}.jump()") { desc = "Flash"; })
    (map [ "n" "o" "x" ] "S" (fn "${flash}.treesitter()") { desc = "Flash Treesitter"; })
    (map "o" "r" (fn "${flash}.remote()") { desc = "Remote Flash"; })
    (map [ "o" "x" ] "R" (fn "${flash}.treesitter_search()") { desc = "Treesitter Search"; })
    (map "c" "<c-s>" (fn "${flash}.toggle()") { desc = "Toggle Flash Search"; })
    (map [ "n" "o" "x" ] "<c-space>"
      (fn ''
        ${flash}.treesitter({
          actions = {
            ["<c-space>"] = "next",
            ["<BS>"] = "prev",
          },
        })
      '')
      { desc = "Treesitter Incremental Selection"; }
    )
  ];
}
