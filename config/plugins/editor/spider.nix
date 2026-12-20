{
  config,
  lib,
  pkgs,
  ...
}:

{
  plugins.spider = {
    enable = true;
  };

  keymaps = [
    {
      mode = [
        "n"
        "x"
      ];
      key = "w";
      action = "<cmd>lua require('spider').motion('w')<CR>";
      options = {
        desc = "Spider w";
        silent = true;
      };
    }
    # Vim's cw changes to the end of the word, like ce, and keeps the space
    # after it (:h cw); spider's w took the space too. On a word's last
    # character cw changes just that character, and on blanks it changes them.
    # Mapped after the operator, not as a normal-mode cw: a normal mapping
    # starting with c would bind which-key's c trigger in every buffer.
    {
      mode = "o";
      key = "w";
      action.__raw = ''
        function()
          if vim.v.operator ~= "c" then
            return "<cmd>lua require('spider').motion('w')<CR>"
          end
          -- 0 blank or end of line, 1 punctuation, 2 word character.
          local function kind(c)
            return (c == "" or c:match("%s")) and 0 or c:match("[%w_]") and 2 or 1
          end
          local line, col = vim.api.nvim_get_current_line(), vim.fn.col(".")
          local here, after = line:sub(col, col), line:sub(col + 1, col + 1)
          if kind(here) == 0 then
            return "<cmd>lua require('spider').motion('w')<CR>"
          end
          if vim.v.count1 == 1 and kind(after) ~= kind(here) then
            return "l"
          end
          return "<cmd>lua require('spider').motion('e')<CR>"
        end
      '';
      options = {
        desc = "Spider w (cw like ce)";
        expr = true;
        silent = true;
      };
    }
    {
      mode = [
        "n"
        "o"
        "x"
      ];
      key = "e";
      action = "<cmd>lua require('spider').motion('e')<CR>";
      options = {
        desc = "Spider e";
        silent = true;
      };
    }
    {
      mode = [
        "n"
        "o"
        "x"
      ];
      key = "b";
      action = "<cmd>lua require('spider').motion('b')<CR>";
      options = {
        desc = "Spider b";
        silent = true;
      };
    }
  ];
}
