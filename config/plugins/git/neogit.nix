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

      # Its diff popup (`d`) supports only Diffview. cipher.diffbandit stands
      # in for that module. Set here because nixvim refuses
      # settings.integrations.diffview without plugins.diffview.
      luaConfig.post = ''
        require("neogit.config").values.integrations.diffview = true
        package.preload["neogit.integrations.diffview"] = function()
          return require("cipher.diffbandit").neogit
        end
      '';

      lazyLoad = {
        enable = true;
        settings = {
          cmd = [ "Neogit" ];
          keys = [
            { __unkeyed-1 = "<leader>gg"; desc = "Neogit"; }
          ];
        };
      };
    };
  };

  keymaps = [
    {
      mode = "n";
      key = "<leader>gg";
      action = ":Neogit<CR>";
      options = {
        silent = true;
        desc = "Neogit";
      };
    }
  ];
}
