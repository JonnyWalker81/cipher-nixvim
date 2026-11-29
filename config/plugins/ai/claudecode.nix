{ keymap, ... }:
let
  inherit (keymap) map;
in
{
  plugins.claudecode = {
    enable = true;
    settings.terminal.provider = "snacks";

    lazyLoad.settings.cmd = [
      "ClaudeCode"
      "ClaudeCodeFocus"
      "ClaudeCodeOpen"
      "ClaudeCodeClose"
      "ClaudeCodeSelectModel"
      "ClaudeCodeAdd"
      "ClaudeCodeSend"
      "ClaudeCodeTreeAdd"
      "ClaudeCodeDiffAccept"
      "ClaudeCodeDiffDeny"
      "ClaudeCodeStart"
      "ClaudeCodeStop"
      "ClaudeCodeStatus"
    ];
  };

  # The plugin runs whichever `claude` is on PATH, so it uses the login and
  # subscription of the user's own install. The module would otherwise put a
  # Nix-built claude-code first on Neovim's PATH.
  dependencies.claude-code.enable = false;

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>a";
      group = "ai";
      mode = [
        "n"
        "v"
      ];
    }
  ];

  keymaps = [
    (map "n" "<leader>ac" "<cmd>ClaudeCode<cr>" { desc = "Toggle Claude"; })
    (map "n" "<leader>af" "<cmd>ClaudeCodeFocus<cr>" { desc = "Focus Claude"; })
    (map "n" "<leader>ar" "<cmd>ClaudeCode --resume<cr>" { desc = "Resume Claude"; })
    (map "n" "<leader>aC" "<cmd>ClaudeCode --continue<cr>" { desc = "Continue Claude"; })
    (map "n" "<leader>ab" "<cmd>ClaudeCodeAdd %<cr>" { desc = "Add current buffer"; })
    (map "v" "<leader>as" "<cmd>ClaudeCodeSend<cr>" { desc = "Send to Claude"; })
    (map "n" "<leader>aa" "<cmd>ClaudeCodeDiffAccept<cr>" { desc = "Accept diff"; })
    (map "n" "<leader>ad" "<cmd>ClaudeCodeDiffDeny<cr>" { desc = "Deny diff"; })
  ];

  files."after/ftplugin/oil.lua".keymaps = [
    (map "n" "<leader>as" "<cmd>ClaudeCodeTreeAdd<cr>" {
      desc = "Add file";
      buffer = true;
    })
  ];
}
