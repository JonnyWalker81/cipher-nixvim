{ lib, ... }:
let
  key = modes: lhs: rhs: desc: {
    __unkeyed-1 = lhs;
    __unkeyed-2 = rhs;
    mode = modes;
    inherit desc;
  };

  both = key [ "n" "x" ];
  normal = key [ "n" ];
in
{
  plugins = {
    sqlite-lua.enable = true;

    yanky = {
      enable = true;

      # Loaded by its keys, not on LazyVim's file events. Loading reads the
      # system clipboard, and xclip reports an error when the clipboard is empty.
      lazyLoad.settings = {
        keys = [
          (both "<leader>p" (lib.nixvim.mkRaw "function() Snacks.picker.yanky() end") "Open Yank History")
          (both "y" "<Plug>(YankyYank)" "Yank Text")
          (both "p" "<Plug>(YankyPutAfter)" "Put Text After Cursor")
          (both "P" "<Plug>(YankyPutBefore)" "Put Text Before Cursor")
          (both "gp" "<Plug>(YankyGPutAfter)" "Put Text After Selection")
          (both "gP" "<Plug>(YankyGPutBefore)" "Put Text Before Selection")
          (normal "[y" "<Plug>(YankyCycleForward)" "Cycle Forward Through Yank History")
          (normal "]y" "<Plug>(YankyCycleBackward)" "Cycle Backward Through Yank History")
          (normal "]p" "<Plug>(YankyPutIndentAfterLinewise)" "Put Indented After Cursor (Linewise)")
          (normal "[p" "<Plug>(YankyPutIndentBeforeLinewise)" "Put Indented Before Cursor (Linewise)")
          (normal "]P" "<Plug>(YankyPutIndentAfterLinewise)" "Put Indented After Cursor (Linewise)")
          (normal "[P" "<Plug>(YankyPutIndentBeforeLinewise)" "Put Indented Before Cursor (Linewise)")
          (normal ">p" "<Plug>(YankyPutIndentAfterShiftRight)" "Put and Indent Right")
          (normal "<p" "<Plug>(YankyPutIndentAfterShiftLeft)" "Put and Indent Left")
          (normal ">P" "<Plug>(YankyPutIndentBeforeShiftRight)" "Put Before and Indent Right")
          (normal "<P" "<Plug>(YankyPutIndentBeforeShiftLeft)" "Put Before and Indent Left")
          (normal "=p" "<Plug>(YankyPutAfterFilter)" "Put After Applying a Filter")
          (normal "=P" "<Plug>(YankyPutBeforeFilter)" "Put Before Applying a Filter")
        ];
      };

      settings = {
        system_clipboard.sync_with_ring.__raw = "not vim.env.SSH_CONNECTION";
        highlight.timer = 150;
        ring = {
          history_length = 100;
          storage = "sqlite";
          storage_path.__raw = "vim.fn.stdpath('data') .. '/databases/yanky.db'";
          sync_with_numbered_registers = true;
          cancel_event = "update";
          ignore_registers = [ "_" ];
          update_register_on_cycle = false;
        };
        preserve_cursor_position = {
          enabled = true;
        };
      };
    };
  };
}
