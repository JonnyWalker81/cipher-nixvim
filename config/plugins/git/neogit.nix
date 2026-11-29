{
  config,
  lib,
  pkgs,
  ...
}:

{
  plugins = {
    neogit = {
      enable = true;
      
      lazyLoad = {
        enable = true;
        settings = {
          cmd = [ "Neogit" ];
          keys = [
            { __unkeyed-1 = "<leader>gn"; desc = "Neogit"; }
          ];
        };
      };
    };
  };

  keymaps = [
    {
      mode = "n";
      key = "<leader>gn";
      action = ":Neogit<CR>";
      options = {
        silent = true;
        desc = "Neogit";
      };
    }
  ];
}
