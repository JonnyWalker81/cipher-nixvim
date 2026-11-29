{ keymap, lib, ... }:
let
  inherit (keymap) map;
  inherit (lib.nixvim) mkRaw;

  dataPath = suffix: mkRaw ''vim.fn.stdpath("data") .. "${suffix}"'';
in
{
  plugins = {
    vim-dadbod.enable = true;
    vim-dadbod-ui.enable = true;
    vim-dadbod-completion.enable = true;

    blink-cmp.settings.sources = {
      default = [ "dadbod" ];
      providers.dadbod = {
        name = "Dadbod";
        module = "vim_dadbod_completion.blink";
      };
    };
  };

  globals = {
    # The built-in SQL omni completion would shadow blink's. Syntax keywords still complete.
    omni_sql_default_compl_type = "syntax";
    loaded_sql_completion = true;

    db_ui_auto_execute_table_helpers = 1;
    db_ui_save_location = dataPath "/dadbod_ui";
    db_ui_show_database_icon = true;
    db_ui_tmp_query_location = dataPath "/dadbod_ui/tmp";
    db_ui_use_nerd_fonts = true;
    db_ui_use_nvim_notify = true;
    # A large query should not run on every save. Run it with <leader>S in the query buffer.
    db_ui_execute_on_save = false;
  };

  keymaps = [
    (map "n" "<leader>D" "<cmd>DBUIToggle<CR>" { desc = "Toggle DBUI"; })
  ];
}
