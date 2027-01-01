{
  lib,
  pkgs,
  inputs,
  keymap,
  ...
}:
let
  inherit (keymap) map fn;

  native = pkgs.callPackage ../../../pkgs/diffbandit { src = inputs.diffbandit; };
  library = "${lib.getLib native}/lib/libdiffbandit_ffi${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}";

  open = args: fn ''require("cipher.diffbandit").open(${args})'';
in
{
  # diffbandit.nvim: side-by-side diffs, staging and commits, for reviewing
  # an agent's uncommitted work, a branch, or a pull request (cipher.pr). Its
  # comments go to the agent with rex-relay's keys (cipher.diffbandit). g?
  # lists its keys; :DiffBandit has the rest (stashes, branches, merges).
  extraPlugins = [
    (pkgs.vimUtils.buildVimPlugin {
      name = "diffbandit.nvim";
      src = inputs.diffbandit-nvim;
      # The native fold functions are given the changes without their line
      # numbers and miss most folds. Use the Lua ones below them instead.
      postPatch = ''
        substituteInPlace lua/diffbandit/diff/fold.lua \
          --replace-fail "if n and n.compute_fold_pairs then" "if false then" \
          --replace-fail "if n and n.compute_fold_triples then" "if false then"
      '';
      # A script for the pager, which exits when loaded as a module.
      nvimSkipModules = [ "diffbandit.pager.cli" ];
    })
  ];

  extraPackages = [ pkgs.gh ];

  # Without this the plugin runs its slower Lua version.
  globals.diffbandit_ffi_lib = library;

  # Stage with `-`: the default <Space> would hide every <leader> key in the
  # diff and the file list.
  # Leave [d and ]d to the diagnostics, which show a pull request's comments.
  # <Tab> folds what has not changed and unfolds it again, as in Neogit.
  extraConfigLua = ''
    require("cipher.diffbandit").setup({
      ui = { fold = { toggle_key = "<Tab>" } },
      actions = { keys = { toggle_stage = "-" } },
      navigation = { document_keys = { top = false, bottom = false } },
      git = { panel = { keys = { toggle_stage = "-" } } },
    })
  '';

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>gv";
      group = "review";
    }
  ];

  keymaps = [
    (map "n" "<leader>gvv" (open "{}") { desc = "Review Uncommitted Changes (DiffBandit)"; })
    # The working tree against the merge base, so what is not committed yet
    # shows too, and the right-hand side is the file itself.
    (map "n" "<leader>gvb" (open ''{ "compare" }'') { desc = "Review Branch vs Base (DiffBandit)"; })
    (map "n" "<leader>gvf" (fn ''require("cipher.diffbandit").log_file()'') {
      desc = "File History (DiffBandit)";
    })
    (map "n" "<leader>gvF" (open ''{ "log" }'') { desc = "Repo History (DiffBandit)"; })
    (map "n" "<leader>gvd" (fn ''require("cipher.pr").pick()'') {
      desc = "Review Pull Request (DiffBandit)";
    })
    (map "n" "<leader>gvD" (fn ''require("cipher.pr").pick({ state = "all" })'') {
      desc = "Review Pull Request, Any State (DiffBandit)";
    })
    (map "n" "<leader>gvq" "<cmd>DiffBandit close<cr>" { desc = "Close DiffBandit"; })
    (map "n" "<leader>gvr" (fn ''require("cipher.diffbandit").refresh()'') {
      desc = "Refresh DiffBandit";
    })
  ];
}
