{
  autoGroups = {
    highlight_yank = { };
    vim_enter = { };
    indentscope = { };
    restore_cursor = { };
    project_local = { };
  };

  autoCmd = [
    # highlight Text on Yank
    # {
    #   group = "highlight_yank";
    #   event = "TextYankPost";
    #   pattern = "*";
    #   callback = {
    #     __raw = "
    #     function()
    #       vim.highlight.on_yank()
    #     end
    #   ";
    #   };
    # }
    {
      event = "TextYankPost";
      pattern = "*";
      command = "lua vim.highlight.on_yank{timeout=500}";
    }
    {
      group = "indentscope";
      event = [ "FileType" ];
      pattern = [
        "help"
        "Startup"
        "startup"
        "neo-tree"
        "Trouble"
        "trouble"
        "notify"
      ];
      callback = {
        __raw = ''
          function()
            vim.b.miniindentscope_disable = true
          end
        '';
      };
    }
    ## Auto-source project-local .nvim.lua on startup (no :trust prompt).
    ## Complements `exrc = true` for projects whose config hasn't been
    ## trust-registered yet. Only runs when cwd has a .nvim.lua file.
    {
      group = "project_local";
      event = [ "VimEnter" ];
      pattern = "*";
      callback = {
        __raw = ''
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
      };
    }

    ## from NVChad https://nvchad.com/docs/recipes (this autocmd will restore the cursor position when opening a file)
    {
      group = "restore_cursor";
      event = [ "BufReadPost" ];
      pattern = "*";
      callback = {
        __raw = ''
          function()
            if
              vim.fn.line "'\"" > 1
              and vim.fn.line "'\"" <= vim.fn.line "$"
              and vim.bo.filetype ~= "commit"
              and vim.fn.index({ "xxd", "gitrebase" }, vim.bo.filetype) == -1
            then
              vim.cmd "normal! g`\""
            end
          end
        '';
      };
    }
  ];
}
