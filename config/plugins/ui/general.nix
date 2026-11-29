{ keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  plugins = {
    neoscroll = {
      enable = false;
      settings = {
        easing_function = "cubic";
      };
    };
    todo-comments.enable = true;
    web-devicons.enable = true;
  };

  keymaps = [
    (map "n" "]t" (fn ''require("todo-comments").jump_next()'') { desc = "Next Todo Comment"; })
    (map "n" "[t" (fn ''require("todo-comments").jump_prev()'') { desc = "Previous Todo Comment"; })
    (map "n" "<leader>xt" "<cmd>Trouble todo toggle<cr>" { desc = "Todo (Trouble)"; })
    (map "n" "<leader>xT" "<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>" {
      desc = "Todo/Fix/Fixme (Trouble)";
    })
  ];
}
