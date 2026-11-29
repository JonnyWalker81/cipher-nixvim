{ lib, ... }:
{
  plugins.supermaven = {
    enable = true;
    settings = {
      keymaps.clear_suggestion = "<C-{>";
      ignore_filetypes = [
        "bigfile"
        "snacks_input"
        "snacks_notif"
      ];
      log_level = "info";
      disable_inline_completion = false;
      disable_keymaps = false;
    };

    luaConfig.post = ''
      -- blink.cmp's <Tab> chain accepts through `ai_accept`. Supermaven cannot
      -- be told to skip its own <Tab> map, and with that map in place blink's
      -- fallback becomes a scheduled feedkeys, which lands a tab after the
      -- keys typed behind it in a macro.
      vim.keymap.del("i", "<Tab>")

      require("cipher.cmp").actions.ai_accept = function()
        local suggestion = require("supermaven-nvim.completion_preview")
        if suggestion.has_suggestion() then
          require("cipher.cmp").create_undo()
          vim.schedule(function()
            suggestion.on_accept_suggestion()
          end)
          return true
        end
      end
    '';

    lazyLoad = {
      enable = lib.mkDefault true;
      settings = {
        event = [ "InsertEnter" ];
        cmd = [ "SupermavenStart" "SupermavenStop" "SupermavenRestart" "SupermavenToggle" "SupermavenUseFree" "SupermavenUsePro" "SupermavenShowLog" "SupermavenClearLog" "SupermavenStatus" ];
      };
    };
  };
}
