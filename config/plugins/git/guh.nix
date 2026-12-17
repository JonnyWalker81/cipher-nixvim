{
  pkgs,
  inputs,
  keymap,
  ...
}:
let
  inherit (keymap) map;
in
{
  # guh.nvim: GitHub (repos, PRs with diff comments, issues, CI logs,
  # notifications) in guh:// buffers, through the gh CLI. It has no setup():
  # plugin/guh.lua defines :Guh and its <Plug>(guh-…) keys, and its own keys
  # are local to guh:// buffers (g? lists them).
  extraPlugins = [
    (pkgs.vimUtils.buildVimPlugin {
      name = "guh.nvim";
      src = inputs.guh;
      # guh.pr needs vim.async (Nvim 0.13+); the require check runs nixpkgs'
      # release nvim, not the nightly this config ships.
      nvimSkipModules = [ "guh.pr" ];
    })
  ];

  extraPackages = [ pkgs.gh ];

  keymaps = [
    (map "n" "<leader>gu" "<cmd>Guh<cr>" { desc = "GitHub: Repo or Notifications (Guh)"; })
    (map "n" "<leader>gU" "<cmd>Guh .<cr>" { desc = "GitHub: Open Target at Cursor (Guh)"; })
  ];
}
