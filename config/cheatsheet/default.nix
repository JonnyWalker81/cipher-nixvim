{ keymap, ... }:
let
  inherit (keymap) map fn;

  # Opens the sheet in a centered float (a floating Rex pane under neorex),
  # read-only; q or <esc> closes it.
  open = ''
    local file = vim.api.nvim_get_runtime_file("cheatsheet/agent-workflow.md", false)[1]
    if not file then return vim.notify("cheatsheet not found", vim.log.levels.ERROR) end
    Snacks.win({
      file = file,
      -- wide enough for the sheet's lines (71 columns), or the whole editor
      width = math.min(80, vim.o.columns - 2),
      height = 0.85,
      border = "rounded",
      title = " Agent workflow cheatsheet ",
      title_pos = "center",
      bo = { modifiable = false, readonly = true, filetype = "markdown" },
      wo = { wrap = false, conceallevel = 0, spell = false, number = false, relativenumber = false },
      keys = { q = "close", ["<esc>"] = "close" },
    })
  '';
in
{
  # The agent review workflow (Rex, neorex, rex-relay, DiffBandit,
  # FFF,
  # multicursor) on one page: <leader>h or :Cheatsheet.
  extraFiles."cheatsheet/agent-workflow.md".source = ./agent-workflow.md;

  userCommands.Cheatsheet = {
    command.__raw = "function() ${open} end";
    desc = "Agent workflow cheatsheet";
  };

  keymaps = [
    (map "n" "<leader>h" (fn open) { desc = "Cheatsheet (agent workflow)"; })
  ];
}
