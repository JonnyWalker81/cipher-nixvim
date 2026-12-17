{ keymap, ... }:
let
  inherit (keymap) map fn;

  close = {
    mode = "n";
    key = "q";
    action = "<cmd>DiffviewClose<cr>";
    description = "Close Diffview";
  };

  # Moving in the file panel opens the diff for the file the cursor lands on,
  # as <tab> and <s-tab> do. The defaults only move the cursor.
  select = key: direction: description: {
    mode = "n";
    inherit key description;
    action.__raw = ''require("diffview.actions").select_${direction}_entry'';
  };
  next = key: select key "next" "Open the diff for the next file";
  prev = key: select key "prev" "Open the diff for the previous file";

  # In a Diffview showing a pull request (cipher.pr): `-` goes back to guh, and
  # Enter, on a line or a selection, comments on the pull request through guh.
  # Elsewhere each keeps its meaning: Oil, staging, change.
  back = fallback: {
    mode = "n";
    key = "-";
    action.__raw = ''function() require("cipher.pr").back(${fallback}) end'';
    description = "Back to the pull request in guh";
  };
  comment = [
    {
      mode = "n";
      key = "<CR>";
      action.__raw = ''function() require("cipher.pr").comment("<CR>") end'';
      description = "Comment on the pull request line (guh)";
    }
    {
      mode = "x";
      key = "<CR>";
      action.__raw = ''function() require("cipher.pr").comment("<CR>") end'';
      description = "Comment on the pull request lines (guh)";
    }
  ];

  # <C-w>w, which neorex also follows from pane to pane.
  cycle = [
    {
      mode = "n";
      key = "<C-n>";
      action = "<cmd>wincmd w<cr>";
      description = "Next Diffview window";
    }
    {
      mode = "n";
      key = "<C-p>";
      action = "<cmd>wincmd W<cr>";
      description = "Previous Diffview window";
    }
  ];
in
{
  plugins.diffview = {
    enable = true;

    lazyLoad.settings.cmd = [
      "DiffviewOpen"
      "DiffviewFileHistory"
      "DiffviewClose"
      "DiffviewToggleFiles"
      "DiffviewFocusFiles"
      "DiffviewRefresh"
      "DiffviewLog"
    ];

    settings = {
      enhanced_diff_hl = true;
      keymaps = {
        view = cycle ++ comment ++ [ (back "nil") ];
        file_panel = cycle ++ [
          (back ''require("diffview.actions").toggle_stage_entry'')
          close
          (next "j")
          (next "<down>")
          (prev "k")
          (prev "<up>")
        ];
        file_history_panel = cycle ++ [ close ];
      };
    };

    # Diffview checks `git version` once per session. When that job comes back
    # without its output, every Diffview command fails with "Not a repo" until
    # Neovim restarts. This repeats the check, and has the next command check
    # again if it still fails.
    luaConfig.post = ''
      local git = require("diffview.vcs.adapters.git").GitAdapter
      local bootstrap = git.run_bootstrap
      git.run_bootstrap = function()
        for _ = 1, 3 do
          bootstrap()
          if git.bootstrap.ok then
            return
          end
        end
        git.bootstrap.done = false
      end

      require("cipher.neorex").diffview()
    '';
  };

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>gv";
      group = "review";
    }
  ];

  keymaps = [
    # --imply-local puts the working tree's files on the right-hand side, so
    # the language server and every edit work in them.
    (map "n" "<leader>gvb" "<cmd>DiffviewOpen origin/HEAD...HEAD --imply-local<cr>" {
      desc = "Review Branch vs Base (Diffview)";
    })
    (map "n" "<leader>gvv" "<cmd>DiffviewOpen<cr>" { desc = "Review Uncommitted Changes (Diffview)"; })
    (map "n" "<leader>gvf" "<cmd>DiffviewFileHistory %<cr>" { desc = "File History (Diffview)"; })
    (map "x" "<leader>gvf" ":DiffviewFileHistory<cr>" { desc = "Range History (Diffview)"; })
    (map "n" "<leader>gvF" "<cmd>DiffviewFileHistory<cr>" { desc = "Repo History (Diffview)"; })
    (map "n" "<leader>gvd" (fn ''require("cipher.pr").pick()'') {
      desc = "Review Pull Request (Diffview)";
    })
    (map "n" "<leader>gvD" (fn ''require("cipher.pr").pick({ state = "all" })'') {
      desc = "Review Pull Request, Any State (Diffview)";
    })
    (map "n" "<leader>gvq" "<cmd>DiffviewClose<cr>" { desc = "Close Diffview"; })
    (map "n" "<leader>gvr" "<cmd>DiffviewRefresh<cr>" { desc = "Refresh Diffview"; })
  ];
}
