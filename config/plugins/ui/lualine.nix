{
  icons,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.nixvim) mkRaw;

  glue = ''require("cipher.lualine")'';

  color = group: mkRaw ''function() return { fg = Snacks.util.color("${group}") } end'';

  lspClient = mkRaw ''
    function()
      local filetype = vim.bo.filetype
      for _, client in ipairs(vim.lsp.get_clients()) do
        if vim.tbl_contains(client.config.filetypes or {}, filetype) then
          return client.name
        end
      end
      return ""
    end
  '';

  gitsignsDiff = mkRaw ''
    function()
      local gitsigns = vim.b.gitsigns_status_dict
      if gitsigns then
        return {
          added = gitsigns.added,
          modified = gitsigns.changed,
          removed = gitsigns.removed,
        }
      end
    end
  '';
in
{
  plugins.lualine = {
    enable = true;
    package = pkgs.vimPlugins.lualine-nvim;
    settings = {
      options = {
        theme = "auto";
        always_divide_middle = true;
        # One global statusline, except in neorex (it sets vim.g.neorex before
        # init.lua): there each Neovim window is its own Rex pane, which can
        # only show a per-window statusline.
        globalstatus.__raw = "vim.g.neorex ~= true";
        disabled_filetypes.statusline = [
          "dashboard"
          "alpha"
        ];
        section_separators = {
          left = "";
          right = "";
        };
      };
      sections = {
        lualine_a = [ "mode" ];
        lualine_b = [ "branch" ];
        lualine_c = [
          (mkRaw "${glue}.root_dir()")
          {
            __unkeyed-1 = "diagnostics";
            symbols = {
              error = icons.diagnostics.Error;
              warn = icons.diagnostics.Warning;
              info = icons.diagnostics.BoldInformation;
              hint = icons.diagnostics.Hint;
            };
          }
          {
            __unkeyed-1 = "filetype";
            icon_only = true;
            separator = "";
            padding = {
              left = 1;
              right = 0;
            };
          }
          { __unkeyed-1 = mkRaw "${glue}.pretty_path()"; }
        ];
        lualine_x = [
          (mkRaw ''require("snacks").profiler.status()'')
          {
            __unkeyed-1 = lspClient;
            color = color "StatusLine";
          }
          {
            __unkeyed-1 = "diff";
            symbols = {
              added = icons.git.LineAdded;
              modified = icons.git.LineModified;
              removed = icons.git.LineRemoved;
            };
            source = gitsignsDiff;
          }
        ];
        lualine_y = [
          {
            __unkeyed-1 = "progress";
            separator = " ";
            padding = {
              left = 1;
              right = 0;
            };
          }
          {
            __unkeyed-1 = "location";
            padding = {
              left = 0;
              right = 1;
            };
          }
        ];
        lualine_z = [
          ''"${icons.ui.Time}" .. os.date("%R")''
        ];
      };
    };
  };
}
