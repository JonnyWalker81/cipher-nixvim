{ keymap, ... }:
let
  inherit (keymap) map fn;
in
{
  # FFF (dmtrKovalenko/fff): fuzzy file finder and live grep with a Rust
  # index, frecency ranking and git status. It owns the main find-files and
  # grep keys; the snacks versions live on <leader>F and <leader>G
  # (snacks/picker.nix). FFF indexes Neovim's cwd, not the project root the
  # snacks pickers used, and it skips git-ignored files (snacks' <a-i> in
  # <leader>F shows them).
  plugins.fff.enable = true;

  keymaps = [
    (map "n" "<leader><space>" (fn "require('fff').find_files()") { desc = "Find Files (FFF)"; })
    (map "n" "<leader>ff" (fn "require('fff').find_files()") { desc = "Find Files (FFF)"; })
    (map "n" "<leader>/" (fn "require('fff').live_grep()") { desc = "Grep (FFF)"; })
    (map "n" "<leader>sg" (fn "require('fff').live_grep()") { desc = "Grep (FFF)"; })
    (map [ "n" "x" ] "<leader>sw" (fn "require('fff').live_grep_under_cursor()") {
      desc = "Grep word or selection (FFF)";
    })
    # Grep the current file's directory. Inside the indexed cwd, prefill the
    # query with FFF's path constraint (`dir/ `) so the existing index is
    # reused; outside it, index that directory instead (FFF re-indexes).
    # Buffers with no file (oil, terminals) grep the whole cwd.
    (map "n" "<leader>sd" (fn ''
      local fff = require("fff")
      if vim.bo.buftype ~= "" or vim.fn.expand("%") == "" then return fff.live_grep() end
      local dir = vim.fn.expand("%:p:h")
      local rel = vim.fs.relpath(vim.uv.cwd(), dir)
      if not rel then return fff.live_grep({ cwd = dir }) end
      fff.live_grep(rel ~= "." and { query = rel .. "/ " } or nil)
    '') { desc = "Grep (File Dir, FFF)"; })
  ];
}
