{ keymap, ... }:
let
  inherit (keymap) map fn;

  step = troubleFn: quickfixCmd: fn ''
    if require("trouble").is_open() then
      require("trouble").${troubleFn}({ skip_groups = true, jump = true })
    else
      local ok, err = pcall(vim.cmd.${quickfixCmd})
      if not ok then
        vim.notify(err, vim.log.levels.ERROR)
      end
    end
  '';
in
{
  plugins.trouble = {
    enable = true;

    lazyLoad = {
      enable = true;
      settings.cmd = "Trouble";
    };

    settings = {
      auto_close = true;
      modes = {
        lsp.win.position = "right";
        preview_split = {
          mode = "diagnostics";
          preview = {
            type = "split";
            relative = "win";
            position = "right";
            size = 0.5;
          };
        };
      };
    };
  };

  keymaps = [
    (map "n" "<leader>xx" "<cmd>Trouble preview_split toggle<cr>" { desc = "Diagnostics (Trouble)"; })
    (map "n" "<leader>xX" "<cmd>Trouble preview_split toggle filter.buf=0<cr>" {
      desc = "Buffer Diagnostics (Trouble)";
    })
    (map "n" "<leader>cs" "<cmd>Trouble symbols toggle<cr>" { desc = "Symbols (Trouble)"; })
    (map "n" "<leader>cS" "<cmd>Trouble lsp toggle<cr>" { desc = "LSP references/definitions/... (Trouble)"; })
    (map "n" "<leader>xL" "<cmd>Trouble loclist toggle<cr>" { desc = "Location List (Trouble)"; })
    (map "n" "<leader>xQ" "<cmd>Trouble qflist toggle<cr>" { desc = "Quickfix List (Trouble)"; })
    (map "n" "[q" (step "prev" "cprev") { desc = "Previous Trouble/Quickfix Item"; })
    (map "n" "]q" (step "next" "cnext") { desc = "Next Trouble/Quickfix Item"; })
  ];
}
