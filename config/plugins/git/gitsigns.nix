{ keymap, ... }:
let
  inherit (keymap) map fn;

  gs = ''require("gitsigns")'';

  navHunk = diffKey: direction: fn ''
    if vim.wo.diff then
      vim.cmd.normal({ "${diffKey}", bang = true })
    else
      ${gs}.nav_hunk("${direction}")
    end
  '';
in
{
  plugins.gitsigns = {
    enable = true;

    lazyLoad = {
      enable = true;
      settings = {
        event = [ "BufReadPre" "BufNewFile" ];
        cmd = "Gitsigns";
        cond.__raw = ''
          function()
            local git_dir = vim.fn.finddir('.git', vim.fn.expand('%:p:h') .. ';')
            return git_dir ~= ""
          end
        '';
      };
    };

    settings = {
      trouble = true;
      current_line_blame = false;
    };
  };

  # LazyVim sets these in gitsigns' on_attach, so they are buffer-local there.
  # They are global here so that Nix declares them. In a buffer gitsigns has
  # not attached to, they do nothing.
  keymaps = [
    (map "n" "]h" (navHunk "]c" "next") { desc = "Next Hunk"; })
    (map "n" "[h" (navHunk "[c" "prev") { desc = "Prev Hunk"; })
    (map "n" "]H" (fn ''${gs}.nav_hunk("last")'') { desc = "Last Hunk"; })
    (map "n" "[H" (fn ''${gs}.nav_hunk("first")'') { desc = "First Hunk"; })
    (map [ "n" "x" ] "<leader>ghs" ":Gitsigns stage_hunk<CR>" { desc = "Stage Hunk"; })
    (map [ "n" "x" ] "<leader>ghr" ":Gitsigns reset_hunk<CR>" { desc = "Reset Hunk"; })
    (map "n" "<leader>ghS" (fn "${gs}.stage_buffer()") { desc = "Stage Buffer"; })
    (map "n" "<leader>ghu" (fn "${gs}.undo_stage_hunk()") { desc = "Undo Stage Hunk"; })
    (map "n" "<leader>ghR" (fn "${gs}.reset_buffer()") { desc = "Reset Buffer"; })
    (map "n" "<leader>ghp" (fn "${gs}.preview_hunk_inline()") { desc = "Preview Hunk Inline"; })
    (map "n" "<leader>ghb" (fn "${gs}.blame_line({ full = true })") { desc = "Blame Line"; })
    (map "n" "<leader>ghB" (fn "${gs}.blame()") { desc = "Blame Buffer"; })
    (map "n" "<leader>ghd" (fn "${gs}.diffthis()") { desc = "Diff This"; })
    (map "n" "<leader>ghD" (fn ''${gs}.diffthis("~")'') { desc = "Diff This ~"; })
    (map [ "o" "x" ] "ih" ":<C-U>Gitsigns select_hunk<CR>" { desc = "GitSigns Select Hunk"; })
  ];
}
