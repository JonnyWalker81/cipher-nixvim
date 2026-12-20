{ keymap, lib, ... }:
let
  inherit (keymap) map fn;
  inherit (lib.nixvim) mkRaw;

  spec = lhs: attrs: { __unkeyed-1 = lhs; mode = [ "n" "x" ]; } // attrs;
  group = lhs: name: spec lhs { group = name; };

  expand = kind: mkRaw ''function() return require("which-key.extras").expand.${kind}() end'';
in
{
  plugins.which-key = {
    enable = true;

    settings = {
      preset = "helix";

      icons = {
        breadcrumb = "»";
        group = "+";
        separator = "";
      };
      win = {
        border = "rounded";
        padding = [
          1
          1
        ];
      };

      # which-key waits for the key after a prefix, but never after a single
      # lowercase letter other than g and z. So in guh's buffers `c`, then
      # `R` after 'timeoutlen', ran the change operator and flash's `R`
      # instead of guh's cR, cC, cM, cc, cr and cv. This trigger only binds
      # where some normal mapping starts with `c`: nowhere but guh's buffers.
      triggers = [
        { __unkeyed-1 = "<auto>"; mode = "nxso"; }
        { __unkeyed-1 = "c"; mode = "n"; }
      ];

      spec = [
        (group "<leader><tab>" "tabs")
        (group "<leader>c" "code")
        (group "<leader>d" "debug")
        (group "<leader>dp" "profiler")
        (group "<leader>f" "file/find")
        (group "<leader>g" "git")
        (group "<leader>gh" "hunks")
        (group "<leader>q" "quit/session")
        (group "<leader>s" "search")
        (group "<leader>u" "ui")
        (group "<leader>x" "diagnostics/quickfix")
        (group "[" "prev")
        (group "]" "next")
        (group "g" "goto")
        (group "gs" "surround")
        (group "z" "fold")
        (spec "<leader>b" { group = "buffer"; expand = expand "buf"; })
        (spec "<leader>w" { group = "windows"; proxy = "<c-w>"; expand = expand "win"; })
        (spec "gx" { desc = "Open with system app"; })
      ];
    };
  };

  keymaps = [
    (map "n" "<leader>?" (fn ''require("which-key").show({ global = false })'') {
      desc = "Buffer Keymaps (which-key)";
    })
    (map "n" "<c-w><space>" (fn ''require("which-key").show({ keys = "<c-w>", loop = true })'') {
      desc = "Window Hydra Mode (which-key)";
    })
  ];
}
