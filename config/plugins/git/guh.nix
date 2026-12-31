{
  pkgs,
  inputs,
  keymap,
  ...
}:
let
  inherit (keymap) map fn;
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

  # guh sets its buffer keys (cR, cC, cc, ...) once a view's data loads, after
  # which-key has read the buffer's keys. Without them which-key's `c` trigger
  # (editor/whichkey.nix) is not bound there, and `c` then `R` after
  # 'timeoutlen' runs the change operator and flash's `R`. Have which-key read
  # the buffer again whenever guh sets its keys.
  #
  # guh asks through vim.ui.select (the cR review and cM merge menus, cr's
  # reply/resolve, "Which comment?") from inside a vim.async task. Snacks'
  # picker yields whatever coroutine it is called from (its yielder), so that
  # task never resumed: the choice was lost and nothing was sent, with no
  # error. Open the menu from the main loop instead.
  #
  # guh aborts any review whose buffer is empty when written, but GitHub, like
  # its web page, takes an approval without a message: for Approve, the buffer
  # starts empty (not guh's ":+1:") and writing it empty approves with none. guh.pr wraps comments.edit_comment when
  # it loads, on first use, so the wrapper has to be in place before that.
  extraConfigLua = ''
    do
      local util = require("guh.util")
      util.await_select = function(items, opts)
        return vim.async.await(3, function(choices, select_opts, on_choice)
          vim.schedule(function()
            vim.ui.select(choices, select_opts, on_choice)
          end)
        end, items, opts)
      end

      local set_default_keymaps = util.set_default_keymaps
      util.set_default_keymaps = function(buf, ...)
        set_default_keymaps(buf, ...)
        local ok, wk = pcall(require, "which-key.buf")
        if ok then
          wk.clear({ buf = buf })
          if buf == vim.api.nvim_get_current_buf() then
            wk.get()
          end
        end
      end

      local comments = require("guh.comments")
      local edit_comment = comments.edit_comment
      comments.edit_comment = function(feat, prnum, content, info, on_confirm)
        local approve = feat == "review" and (info and info.title or ""):match("^Approve ")
        -- guh prefills ":+1:" so an approval could be written at all; it
        -- would be sent as the message. Start empty, as GitHub's page does.
        if approve then
          content = { "" }
        end
        edit_comment(feat, prnum, content, info, on_confirm)
        local buf = vim.api.nvim_get_current_buf()
        if not approve or not vim.api.nvim_buf_get_name(buf):match("/review/" .. prnum .. "$") then
          return
        end
        -- guh's write handler, less its abort on an empty buffer. Its wipeout
        -- handler still aborts when the buffer goes unwritten (ZQ).
        for _, au in ipairs(vim.api.nvim_get_autocmds({ event = "BufWriteCmd", buffer = buf })) do
          vim.api.nvim_del_autocmd(au.id)
        end
        vim.api.nvim_create_autocmd("BufWriteCmd", {
          buffer = buf,
          once = true,
          callback = function()
            local input = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
            vim.bo[buf].modified = false
            vim.schedule(function()
              on_confirm(input)
            end)
          end,
        })
      end
    end
  '';

  # `dv` in a guh pull request buffer opens it side by side in DiffBandit, where
  # `-` comes back (cipher.pr). guh's own d-keys are dd, dz and dl.
  autoGroups.cipher_guh.clear = true;
  autoCmd = [
    {
      event = "BufEnter";
      pattern = "guh://*";
      group = "cipher_guh";
      callback.__raw = ''
        function(e)
          vim.keymap.set("n", "dv", function()
            require("cipher.pr").from_guh()
          end, { buffer = e.buf, desc = "Pull Request in DiffBandit" })
        end
      '';
    }
    {
      event = [ "BufNew" "BufFilePost" "BufWinEnter" ];
      pattern = [ "guh://*/comment/*" "guh://*/review/*" "guh://*/merge/*" ];
      group = "cipher_guh";
      callback.__raw = ''function(e) require("cipher.pr").hold(e.buf) end'';
    }
    {
      event = "BufWipeout";
      pattern = [ "guh://*/comment/*" "guh://*/review/*" "guh://*/merge/*" ];
      group = "cipher_guh";
      callback.__raw = ''function(e) require("cipher.pr").release(e.buf) end'';
    }
    {
      event = "BufWinLeave";
      pattern = [ "guh://*/prdiff/*" "guh://*/prcomments/*" ];
      group = "cipher_guh";
      callback.__raw = ''function(e) require("cipher.pr").close_pair(e.buf) end'';
    }
    # guh's `c:` runs `gh pr edit` in a terminal in a new tab but leaves it in
    # Normal mode, where its menu never sees the keys (space is the leader).
    {
      event = "TermOpen";
      group = "cipher_guh";
      callback.__raw = ''
        function(e)
          if (vim.b[e.buf].guh or {}).feat == "edit" then
            vim.cmd.startinsert()
          end
        end
      '';
    }
  ];

  keymaps = [
    (map "n" "<leader>gu" "<cmd>Guh<cr>" { desc = "GitHub: Repo or Notifications (Guh)"; })
    (map "n" "<leader>gU" "<cmd>Guh .<cr>" { desc = "GitHub: Open Target at Cursor (Guh)"; })
    (map "n" "<leader>gq" (fn ''require("cipher.pr").close_guh()'') { desc = "Close All Guh Buffers"; })
    # Beside <leader>gvd and <leader>gvD, which open the pick in DiffBandit.
    (map "n" "<leader>gvg" (fn ''require("cipher.pr").guh()'') { desc = "Review Pull Request (Guh)"; })
    (map "n" "<leader>gvG" (fn ''require("cipher.pr").guh({ state = "all" })'') {
      desc = "Review Pull Request, Any State (Guh)";
    })
  ];
}
