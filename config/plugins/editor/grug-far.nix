{ keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  plugins.grug-far = {
    enable = true;
    settings.headerMaxWidth = 80;
  };

  keymaps = [
    (map [ "n" "x" ] "<leader>sr"
      (fn ''
        local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
        require("grug-far").open({
          transient = true,
          prefills = {
            filesFilter = ext and ext ~= "" and "*." .. ext or nil,
          },
        })
      '')
      { desc = "Search and Replace"; }
    )
  ];
}
