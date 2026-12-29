{ keymap, lib, ... }:
let
  inherit (keymap) map fn;

  root = ''require("cipher.root").get()'';

  # Like LazyVim.pick: `pick` opens in the project root, `pickCwd` where Neovim is.
  pick = source: fn ''Snacks.picker.pick("${source}", { cwd = ${root} })'';
  pickCwd = source: fn ''Snacks.picker.pick("${source}")'';
  # Special buffers such as oil and terminals have no directory on disk, so they fall back to cwd.
  pickFileDir =
    source:
    fn ''Snacks.picker.pick("${source}", { cwd = vim.bo.buftype == "" and vim.fn.expand("%:p:h") or nil })'';
  picker = source: fn "Snacks.picker.${source}()";
  pickerWith = source: opts: fn "Snacks.picker.${source}(${opts})";

  # Every file of the project, gitignored and hidden ones too, but for folders
  # that tools fill with thousands of files. dist and build stay in.
  pickAll = fn ''Snacks.picker.files({ cwd = ${root}, hidden = true, ignored = true, exclude = ${lib.nixvim.toLuaObject generated} })'';
  generated = [
    "node_modules"
    "bower_components"
    ".pnpm-store"
    ".next"
    ".turbo"
    ".cache"
    ".direnv"
    ".venv"
    "venv"
    "__pycache__"
    ".mypy_cache"
    ".pytest_cache"
    ".ruff_cache"
    "target"
    ".zig-cache"
    "zig-cache"
    ".stack-work"
    "dist-newstyle"
    "_build"
    ".gradle"
    ".terraform"
    ".DS_Store"
  ];

  lazyvim = [
    (map "n" "<leader>," (picker "buffers") { desc = "Buffers"; })
    (map "n" "<leader>:" (picker "command_history") { desc = "Command History"; })
    (map "n" "<leader>n" (picker "notifications") { desc = "Notification History"; })

    (map "n" "<leader>fb" (picker "buffers") { desc = "Buffers"; })
    (map "n" "<leader>fB" (pickerWith "buffers" "{ hidden = true, nofile = true }") { desc = "Buffers (all)"; })
    (map "n" "<leader>fF" (pickCwd "files") { desc = "Find Files (cwd)"; })
    (map "n" "<leader>fg" (picker "git_files") { desc = "Find Files (git-files)"; })
    (map "n" "<leader>fr" (pick "recent") { desc = "Recent"; })
    (map "n" "<leader>fR" (pickerWith "recent" "{ filter = { cwd = true } }") { desc = "Recent (cwd)"; })
    (map "n" "<leader>fp" (picker "projects") { desc = "Projects"; })

    (map "n" "<leader>gd" (picker "git_diff") { desc = "Git Diff (hunks)"; })
    (map "n" "<leader>gD" (pickerWith "git_diff" ''{ base = "origin", group = true }'') { desc = "Git Diff (origin)"; })
    (map "n" "<leader>gs" (picker "git_status") { desc = "Git Status"; })
    (map "n" "<leader>gS" (picker "git_stash") { desc = "Git Stash"; })
    (map "n" "<leader>gW" (fn ''require("cipher.worktrees").pick()'') { desc = "Git Worktrees (open in a tab)"; })
    (map "n" "<leader>gi" (picker "gh_issue") { desc = "GitHub Issues (open)"; })
    (map "n" "<leader>gI" (pickerWith "gh_issue" ''{ state = "all" }'') { desc = "GitHub Issues (all)"; })
    (map "n" "<leader>gp" (picker "gh_pr") { desc = "GitHub Pull Requests (open)"; })
    (map "n" "<leader>gP" (pickerWith "gh_pr" ''{ state = "all" }'') { desc = "GitHub Pull Requests (all)"; })

    (map "n" "<leader>sb" (picker "lines") { desc = "Buffer Lines"; })
    (map "n" "<leader>sB" (picker "grep_buffers") { desc = "Grep Open Buffers"; })
    (map "n" "<leader>sG" (pickCwd "grep") { desc = "Grep (cwd)"; })
    (map [ "n" "x" ] "<leader>sW" (pickCwd "grep_word") { desc = "Visual selection or word (cwd)"; })

    (map "n" "<leader>s\"" (picker "registers") { desc = "Registers"; })
    (map "n" "<leader>s/" (picker "search_history") { desc = "Search History"; })
    (map "n" "<leader>sa" (picker "autocmds") { desc = "Autocmds"; })
    (map "n" "<leader>sc" (picker "command_history") { desc = "Command History"; })
    (map "n" "<leader>sC" (picker "commands") { desc = "Commands"; })
    (map "n" "<leader>sD" (picker "diagnostics_buffer") { desc = "Buffer Diagnostics"; })
    (map "n" "<leader>sh" (picker "help") { desc = "Help Pages"; })
    (map "n" "<leader>sH" (picker "highlights") { desc = "Highlights"; })
    (map "n" "<leader>si" (picker "icons") { desc = "Icons"; })
    (map "n" "<leader>sj" (picker "jumps") { desc = "Jumps"; })
    (map "n" "<leader>sk" (picker "keymaps") { desc = "Keymaps"; })
    (map "n" "<leader>sl" (picker "loclist") { desc = "Location List"; })
    (map "n" "<leader>sM" (picker "man") { desc = "Man Pages"; })
    (map "n" "<leader>sm" (picker "marks") { desc = "Marks"; })
    (map "n" "<leader>sR" (picker "resume") { desc = "Resume"; })
    (map "n" "<leader>sq" (picker "qflist") { desc = "Quickfix List"; })
    (map "n" "<leader>su" (picker "undo") { desc = "Undotree"; })
    (map "n" "<leader>st" (picker "todo_comments") { desc = "Todo"; })
    (map "n" "<leader>sT" (pickerWith "todo_comments" ''{ keywords = { "TODO", "FIX", "FIXME" } }'') {
      desc = "Todo/Fix/Fixme";
    })

    (map "n" "<leader>uC" (picker "colorschemes") { desc = "Colorschemes"; })
  ];

  inputKey = action: {
    __unkeyed-1 = action;
    mode = [
      "n"
      "i"
    ];
  };

  own = [
    # FFF (editor/fff.nix) took <leader><space>, <leader>/,
    # <leader>sg, <leader>sw and <leader>sd; the snacks file and grep pickers moved here.
    (map "n" "<leader>F" pickAll { desc = "Find All Files (with ignored, Root Dir)"; })
    (map "n" "<leader>G" (pick "grep") { desc = "Grep (snacks, Root Dir)"; })
    # Most recently entered first, without the current buffer, so the highlighted
    # entry is the previous buffer and Enter switches back (lua/cipher/buffers.lua).
    (map "n" "<leader>bb" (fn ''require("cipher.buffers").pick()'') { desc = "Buffers (Most Recent First)"; })
    (map "n" "<leader>fd" (pickFileDir "files") { desc = "Find Files (File Dir)"; })
    # Like Emacs find-file: the prompt is a path, the list follows the folder
    # typed so far, and a path that matches nothing opens as a new file
    # (lua/cipher/find_file.lua).
    # Like Emacs' SPC f f; <leader><space> is FFF.
    (map "n" "<leader>ff" (fn ''require("cipher.find_file").pick()'') { desc = "Find or Create File (path)"; })
    (map "n" "<leader>fc" (fn ''require("cipher.find_file").pick()'') { desc = "Find or Create File (path)"; })
    (map "n" "<leader>xd" (picker "diagnostics") { desc = "Diagnostics (Picker)"; })
    (map "n" "<leader>fO" (picker "smart") { desc = "Find Smart (Frecency)"; })
    (map "n" "<leader>fS" (pickerWith "spelling" ''{ layout = { preset = "select" } }'') {
      desc = "Find spelling suggestions";
    })
  ];
in
{
  # Numbers each entry into a buffer for <leader>bb's order (lua/cipher/buffers.lua).
  autoGroups.cipher_buffers_mru.clear = true;
  autoCmd = [
    {
      group = "cipher_buffers_mru";
      event = "BufEnter";
      callback.__raw = ''function(event) require("cipher.buffers").touch(event.buf) end'';
    }
    {
      group = "cipher_buffers_mru";
      event = "BufWipeout";
      callback.__raw = ''function(event) require("cipher.buffers").forget(event.buf) end'';
    }
  ];

  plugins.snacks.settings.picker = {
    ui_select = true;
    # Under neorex every shown window is external and each tab page keeps one
    # hidden ordinary "anchor" window. Picking a file from a non-file window
    # (the alpha dashboard, a terminal) made snacks skip the non-file windows
    # and fall back to the last ordinary one -- the anchor -- so the file
    # opened where no pane shows it. In neorex, open into the window the
    # picker was started from instead.
    main.__raw = "vim.g.neorex and { file = false } or nil";
    layouts.default.__raw = ''
      {
        reverse = true,
        layout = {
          box = "horizontal",
          backdrop = true,
          width = 0.8,
          height = 0.9,
          border = "none",
          {
            box = "vertical",
            { win = "list", title = " Results ", title_pos = "center", border = "rounded" },
            { win = "input", height = 1, border = "rounded", title = "{title} {live} {flags}", title_pos = "center" },
          },
          {
            win = "preview",
            title = "{preview:Preview}",
            width = 0.45,
            border = "rounded",
            title_pos = "center",
          },
        },
      }
    '';
    matcher = {
      frecency = true;
    };

    win.input.keys = {
      "<a-c>" = inputKey "toggle_cwd";
      "<a-t>" = inputKey "trouble_open";
      "<a-s>" = inputKey "flash";
      s.__unkeyed-1 = "flash";
    };

    actions = {
      toggle_cwd.__raw = ''
        function(p)
          local root = require("cipher.root").get({ buf = p.input.filter.current_buf })
          local cwd = vim.fs.normalize(vim.uv.cwd() or ".")
          p:set_cwd(p:cwd() == root and cwd or root)
          p:find()
        end
      '';
      trouble_open.__raw = ''
        function(...)
          return require("trouble.sources.snacks").actions.trouble_open.action(...)
        end
      '';
      flash.__raw = ''
        function(picker)
          require("flash").jump({
            pattern = "^",
            label = { after = { 0, 0 } },
            search = {
              mode = "search",
              exclude = {
                function(win)
                  return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "snacks_picker_list"
                end,
              },
            },
            action = function(match)
              local idx = picker.list:row2idx(match.pos[1])
              picker.list:_move(idx, true, true)
            end,
          })
        end
      '';
    };
  };

  keymaps = lazyvim ++ own;
}
