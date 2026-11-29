{ keymap, lib, ... }:
let
  inherit (keymap) map fn;
  inherit (lib.nixvim) mkRaw toLuaObject;

  goTest = name: builder: {
    inherit name;
    builder = mkRaw builder;
    condition.filetype = [ "go" ];
  };

  templates = [
    (goTest "go test (current dir)" ''
      function()
        return { cmd = { "go" }, args = { "test", "-v", "./..." }, cwd = vim.fn.getcwd() }
      end
    '')
    (
      goTest "go test -run (filtered)" ''
        function(params)
          local args = { "test", "-v" }
          if params.pattern and params.pattern ~= "" then
            vim.list_extend(args, { "-run", params.pattern })
          end
          table.insert(args, "./...")
          return { cmd = { "go" }, args = args, cwd = vim.fn.getcwd() }
        end
      ''
      // {
        params.pattern = {
          type = "string";
          desc = "Test name pattern for -run flag";
          default = "";
        };
      }
    )
    (goTest "go test (current package)" ''
      function()
        return { cmd = { "go" }, args = { "test", "-v", "." }, cwd = vim.fn.expand("%:p:h") }
      end
    '')
  ];

  runTask = name: fn ''require("overseer").run_task({ name = "${name}" })'';

  restartLast = fn ''
    local overseer = require("overseer")
    local tasks = overseer.list_tasks({ sort = require("overseer.task_list").sort_finished_recently })
    if vim.tbl_isempty(tasks) then
      vim.notify("No tasks found", vim.log.levels.WARN)
    else
      overseer.run_action(tasks[1], "restart")
    end
  '';
in
{
  plugins.overseer = {
    enable = true;
    settings = {
      dap = false;
      task_list = {
        direction = "bottom";
        min_height = 10;
        max_height = 25;
        keymaps = {
          "<C-j>" = false;
          "<C-k>" = false;
        };
      };
      form.win_opts.winblend = 0;
      task_win.win_opts.winblend = 0;
    };
    luaConfig.post = lib.concatMapStrings (template: ''
      require("overseer").register_template(${toLuaObject template})
    '') templates;
  };

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>o";
      group = "overseer";
    }
  ];

  keymaps = [
    (map "n" "<leader>ow" "<cmd>OverseerToggle!<cr>" { desc = "Task list"; })
    (map "n" "<leader>oo" "<cmd>OverseerRun<cr>" { desc = "Run task"; })
    (map "n" "<leader>ot" "<cmd>OverseerTaskAction<cr>" { desc = "Task action"; })

    (map "n" "<leader>or" restartLast { desc = "Restart last task"; })
    (map "n" "<leader>og" (runTask "go test (current dir)") { desc = "Go test (all)"; })
    (map "n" "<leader>oG" (runTask "go test -run (filtered)") { desc = "Go test (filtered)"; })
    (map "n" "<leader>op" (runTask "go test (current package)") { desc = "Go test (package)"; })
  ];
}
