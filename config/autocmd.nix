{ lib, ... }:
let
  autoCmd = [
    {
      group = "cipher_checktime";
      # BufEnter and CursorHold pick up edits a CLI agent makes from another
      # Rex pane without waiting for Neovim to regain focus.
      event = [
        "FocusGained"
        "TermClose"
        "TermLeave"
        "BufEnter"
        "CursorHold"
      ];
      callback.__raw = ''
        function(args)
          if vim.o.buftype == "nofile" or vim.fn.getcmdwintype() ~= "" then
            return
          end
          vim.cmd("checktime")
          -- An open Diffview doesn't notice files changing on disk: refresh it
          -- when Neovim regains focus (not on every CursorHold).
          if args.event == "FocusGained" and package.loaded["diffview"] then
            local ok, lib = pcall(require, "diffview.lib")
            if ok and lib.get_current_view() then
              vim.cmd("DiffviewRefresh")
            end
          end
        end
      '';
    }
    {
      group = "cipher_highlight_yank";
      event = "TextYankPost";
      callback.__raw = ''
        function()
          if vim.fn.has("nvim-0.13") == 1 then
            vim.hl.hl_op()
          else
            (vim.hl or vim.highlight).on_yank()
          end
        end
      '';
    }
    # The user's own, not LazyVim's. The clipboard provider writes to the
    # clipboard of the machine Neovim runs on. When the terminal showing Neovim
    # is on another machine, as with a remote Rex session or over SSH, that is
    # the wrong one. OSC 52 has the terminal set its own clipboard as well.
    {
      group = "cipher_osc52_yank";
      event = "TextYankPost";
      callback.__raw = ''
        function()
          local event = vim.v.event
          local unnamed = event.regname == "" and vim.o.clipboard:find("unnamedplus", 1, true)
          if event.regname ~= "+" and not unnamed then
            return
          end
          local lines = vim.list_extend({}, event.regcontents)
          if event.regtype == "V" then
            lines[#lines + 1] = ""
          end
          require("vim.ui.clipboard.osc52").copy("+")(lines)
        end
      '';
    }
    {
      group = "cipher_resize_splits";
      event = "VimResized";
      callback.__raw = ''
        function()
          local current_tab = vim.fn.tabpagenr()
          vim.cmd("tabdo wincmd =")
          vim.cmd("tabnext " .. current_tab)
        end
      '';
    }
    {
      group = "cipher_last_loc";
      event = "BufReadPost";
      callback.__raw = ''
        function(event)
          local exclude = { "gitcommit" }
          local buf = event.buf
          if vim.tbl_contains(exclude, vim.bo[buf].filetype) or vim.b[buf].cipher_last_loc then
            return
          end
          vim.b[buf].cipher_last_loc = true
          local mark = vim.api.nvim_buf_get_mark(buf, '"')
          local lcount = vim.api.nvim_buf_line_count(buf)
          if mark[1] > 0 and mark[1] <= lcount then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
          end
        end
      '';
    }
    {
      group = "cipher_close_with_q";
      event = "FileType";
      pattern = [
        "PlenaryTestPopup"
        "checkhealth"
        "dap-float"
        "dbout"
        "gitsigns-blame"
        "grug-far"
        "help"
        "lspinfo"
        "neotest-output"
        "neotest-output-panel"
        "neotest-summary"
        "notify"
        "qf"
        "startuptime"
        "tsplayground"
      ];
      callback.__raw = ''
        function(event)
          vim.bo[event.buf].buflisted = false
          vim.schedule(function()
            vim.keymap.set("n", "q", function()
              vim.cmd("close")
              pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
            end, {
              buffer = event.buf,
              silent = true,
              desc = "Quit buffer",
            })
          end)
        end
      '';
    }
    {
      group = "cipher_man_unlisted";
      event = "FileType";
      pattern = "man";
      callback.__raw = ''
        function(event)
          vim.bo[event.buf].buflisted = false
        end
      '';
    }
    {
      group = "cipher_wrap_spell";
      event = "FileType";
      pattern = [
        "text"
        "plaintex"
        "typst"
        "gitcommit"
        "markdown"
      ];
      callback.__raw = ''
        function()
          vim.opt_local.wrap = true
          vim.opt_local.spell = true
        end
      '';
    }
    {
      group = "cipher_json_conceal";
      event = "FileType";
      pattern = [
        "json"
        "jsonc"
        "json5"
      ];
      callback.__raw = ''
        function()
          vim.opt_local.conceallevel = 0
        end
      '';
    }
    {
      group = "cipher_auto_create_dir";
      event = "BufWritePre";
      callback.__raw = ''
        function(event)
          if event.match:match("^%w%w+:[\\/][\\/]") then
            return
          end
          local file = vim.uv.fs_realpath(event.match) or event.match
          vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
        end
      '';
    }
    # Source ./.nvim.lua from cwd on startup, bypassing the exrc/:trust prompt.
    # Complements `exrc = true` in settings.nix for projects whose config has
    # not been trust-registered. Errors are pcalled so a broken file surfaces
    # as a notification rather than a startup abort.
    {
      group = "cipher_project_local";
      event = "VimEnter";
      callback.__raw = ''
        function()
          local cfg = vim.fn.getcwd() .. '/.nvim.lua'
          if vim.fn.filereadable(cfg) == 1 then
            local ok, err = pcall(vim.cmd, 'source ' .. vim.fn.fnameescape(cfg))
            if not ok then
              vim.notify('failed to source ' .. cfg .. ': ' .. tostring(err), vim.log.levels.WARN)
            end
          end
        end
      '';
    }
  ];
in
{
  inherit autoCmd;

  autoGroups = lib.genAttrs (map (cmd: cmd.group) autoCmd) (_: {
    clear = true;
  });
}
