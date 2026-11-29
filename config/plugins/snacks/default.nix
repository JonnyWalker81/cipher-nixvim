{ config, keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  imports = [
    ./bigfile.nix
    ./bufdelete.nix
    ./explorer.nix
    ./lazygit.nix
    ./picker.nix
    ./scratch.nix
    ./terminal.nix
    ./zen.nix
  ];

  plugins.snacks = {
    enable = true;

    settings = {
      # Off by default for performance. Each one redraws on cursor movement.
      animate.enabled = false;
      indent.enabled = false;
      scroll.enabled = false;
      scope.enabled = false;

      image.enabled = true;
      input.enabled = true;
      notifier.enabled = true;
      statuscolumn = {
        enabled = true;

        folds = {
          open = true;
          git_hl = config.plugins.gitsigns.enable;
        };
      };
    };
  };

  keymaps = [
    (map "n" "<leader>un" (fn "Snacks.notifier.hide()") { desc = "Dismiss All Notifications"; })
  ];
}
