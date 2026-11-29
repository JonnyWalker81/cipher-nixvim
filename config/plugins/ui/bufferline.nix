{
  icons,
  keymap,
  lib,
  ...
}:
let
  inherit (keymap) map fn;
  inherit (lib.nixvim) mkRaw toLuaObject;

  bufdelete = mkRaw "function(n) Snacks.bufdelete(n) end";

  filetypeIcons = {
    octo = " ";
    gh = " ";
    "markdown.gh" = " ";
  };
in
{
  plugins = {
    bufferline = {
      enable = true;
      settings = {
        highlights = {
          background = {
            bg = "#252434";
            fg = "#605f6f";
          };

          buffer_selected = {
            bg = "#1E1D2D";
            fg = "#D9E0EE";
          };
          buffer_visible = {
            fg = "#605f6f";
            bg = "#252434";
          };

          error = {
            fg = "#605f6f";
            bg = "#252434";
          };
          error_diagnostic = {
            fg = "#605f6f";
            bg = "#252434";
          };

          close_button = {
            fg = "#605f6f";
            bg = "#252434";
          };
          close_button_visible = {
            fg = "#605f6f";
            bg = "#252434";
          };
          fill = {
            bg = "#1E1D2D";
            fg = "#605f6f";
          };
          indicator_selected = {
            bg = "#1E1D2D";
            fg = "#1E1D2D";
          };

          modified = {
            fg = "#F38BA8";
            bg = "#252434";
          };
          modified_visible = {
            fg = "#F38BA8";
            bg = "#252434";
          };
          modified_selected = {
            fg = "#ABE9B3";
            bg = "#1E1D2D";
          };

          separator = {
            bg = "#252434";
            fg = "#252434";
          };
          separator_visible = {
            bg = "#252434";
            fg = "#252434";
          };
          separator_selected = {
            bg = "#252434";
            fg = "#252434";
          };

          duplicate = {
            fg = "NONE";
            bg = "#252434";
          };
          duplicate_selected = {
            fg = "#F38BA8";
            bg = "#1E1D2D";
          };
          duplicate_visible = {
            fg = "#89B4FA";
            bg = "#252434";
          };
        };

        options = {
          close_command = bufdelete;
          right_mouse_command = bufdelete;
          diagnostics = "nvim_lsp";
          always_show_bufferline = false;
          diagnostics_indicator = mkRaw ''
            function(_, _, diag)
              local ret = (diag.error and "${icons.diagnostics.Error}" .. diag.error .. " " or "")
                .. (diag.warning and "${icons.diagnostics.Warning}" .. diag.warning or "")
              return vim.trim(ret)
            end
          '';
          offsets = [ { filetype = "snacks_layout_box"; } ];
          get_element_icon = mkRaw ''
            function(opts)
              return (${toLuaObject filetypeIcons})[opts.filetype]
            end
          '';
        };
      };
    };
  };

  # Keeps the tabline right after a session restore.
  autoCmd = [
    {
      event = [
        "BufAdd"
        "BufDelete"
      ];
      callback = fn "vim.schedule(function() pcall(nvim_bufferline) end)";
    }
  ];

  keymaps = [
    (map "n" "<leader>bp" "<Cmd>BufferLineTogglePin<CR>" { desc = "Toggle Pin"; })
    (map "n" "<leader>bP" "<Cmd>BufferLineGroupClose ungrouped<CR>" { desc = "Delete Non-Pinned Buffers"; })
    (map "n" "<leader>br" "<Cmd>BufferLineCloseRight<CR>" { desc = "Delete Buffers to the Right"; })
    (map "n" "<leader>bl" "<Cmd>BufferLineCloseLeft<CR>" { desc = "Delete Buffers to the Left"; })
    (map "n" "<S-h>" "<cmd>BufferLineCyclePrev<cr>" { desc = "Prev Buffer"; })
    (map "n" "<S-l>" "<cmd>BufferLineCycleNext<cr>" { desc = "Next Buffer"; })
    (map "n" "[b" "<cmd>BufferLineCyclePrev<cr>" { desc = "Prev Buffer"; })
    (map "n" "]b" "<cmd>BufferLineCycleNext<cr>" { desc = "Next Buffer"; })
    (map "n" "[B" "<cmd>BufferLineMovePrev<cr>" { desc = "Move buffer prev"; })
    (map "n" "]B" "<cmd>BufferLineMoveNext<cr>" { desc = "Move buffer next"; })
    (map "n" "<leader>bj" "<cmd>BufferLinePick<cr>" { desc = "Pick Buffer"; })

    (map "n" "<C-Tab>" "<cmd>BufferLineCycleNext<cr>" { desc = "Cycle to next buffer"; })
    (map "n" "<C-S-Tab>" "<cmd>BufferLineCyclePrev<cr>" { desc = "Cycle to previous buffer"; })
  ];
}
