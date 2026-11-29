{
  plugins.lint = {
    enable = true;

    autoCmd = {
      group = "nvim-lint";
      event = [
        "BufWritePost"
        "BufReadPost"
        "InsertLeave"
      ];
      callback.__raw = ''function() require("cipher.lint").debounced() end'';
    };
  };

  autoGroups."nvim-lint".clear = true;
}
