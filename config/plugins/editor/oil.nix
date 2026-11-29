{ keymap, ... }:
{
  plugins.oil = {
    enable = true;

    lazyLoad = {
      enable = true;
      settings.cmd = [ "Oil" ];
    };

    settings = {
      view_options = {
        show_hidden = true;
      };
      keymaps = {
        "q" = "actions.close";
      };
    };
  };

  keymaps = [
    (keymap.map "n" "-" "<cmd>Oil<cr>" { desc = "Open parent directory"; })
  ];
}
