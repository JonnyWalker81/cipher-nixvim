{ lib, ... }:
let
  inherit (lib.nixvim) mkRaw toLuaObject;

  move = {
    enable = true;
    set_jumps = true;
    keys = {
      goto_next_start = {
        "]f" = "@function.outer";
        "]c" = "@class.outer";
        "]a" = "@parameter.inner";
      };
      goto_next_end = {
        "]F" = "@function.outer";
        "]C" = "@class.outer";
        "]A" = "@parameter.inner";
      };
      goto_previous_start = {
        "[f" = "@function.outer";
        "[c" = "@class.outer";
        "[a" = "@parameter.inner";
      };
      goto_previous_end = {
        "[F" = "@function.outer";
        "[C" = "@class.outer";
        "[A" = "@parameter.inner";
      };
    };
  };
in
{
  # The plugin also ships the textobjects queries that mini.ai's treesitter
  # specs read.
  plugins.treesitter-textobjects.enable = true;

  extraConfigLua = ''
    require("cipher.treesitter").setup(${toLuaObject { inherit move; }})
  '';

  autoGroups.cipher_treesitter_textobjects.clear = true;

  autoCmd = [
    {
      group = "cipher_treesitter_textobjects";
      event = "FileType";
      callback = mkRaw ''function(event) require("cipher.treesitter").attach(event.buf) end'';
    }
  ];
}
