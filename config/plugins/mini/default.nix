{ config, lib, ... }:
let
  inherit (lib.nixvim) mkRaw toLuaObject;

  genSpec = ''require("mini.ai").gen_spec'';
  treesitter = captures: mkRaw "${genSpec}.treesitter(${toLuaObject captures})";

  textObject = key: desc: { inherit key desc; };

  textObjects = [
    (textObject " " "whitespace")
    (textObject "\"" "\" string")
    (textObject "'" "' string")
    (textObject "(" "() block")
    (textObject ")" "() block with ws")
    (textObject "<" "<> block")
    (textObject ">" "<> block with ws")
    (textObject "?" "user prompt")
    (textObject "U" "use/call without dot")
    (textObject "[" "[] block")
    (textObject "]" "[] block with ws")
    (textObject "_" "underscore")
    (textObject "`" "` string")
    (textObject "a" "argument")
    (textObject "b" ")]} block")
    (textObject "c" "class")
    (textObject "d" "digit(s)")
    (textObject "e" "CamelCase / snake_case")
    (textObject "f" "function")
    (textObject "g" "entire file")
    (textObject "i" "indent")
    (textObject "o" "block, conditional, loop")
    (textObject "q" "quote `\"'")
    (textObject "t" "tag")
    (textObject "u" "use/call")
    (textObject "{" "{} block")
    (textObject "}" "{} with ws")
  ];

  textObjectPrefixes = {
    a = "around";
    i = "inside";
    an = "next";
    "in" = "next";
    al = "last";
    il = "last";
  };

  operatorPending = spec: spec // { mode = [ "o" "x" ]; };

  textObjectLabels = lib.concatLists (
    lib.mapAttrsToList (
      prefix: group:
      [ (operatorPending { __unkeyed-1 = prefix; inherit group; }) ]
      ++ map (
        { key, desc }: operatorPending { __unkeyed-1 = prefix + key; inherit desc; }
      ) textObjects
    ) textObjectPrefixes
  );

  pairs = {
    modes = {
      insert = true;
      command = true;
      terminal = false;
    };
    skip_next = ''[%w%%%'%[%"%.%`%$]'';
    skip_ts = [ "string" ];
    skip_unbalanced = true;
    markdown = true;
  };
in
{
  imports = [
    ./files.nix
    ./git.nix
    ./surround.nix
  ];

  plugins = {
    mini = {
      enable = true;
      mockDevIcons = true;

      modules = {
        ai = {
          n_lines = 500;
          custom_textobjects = {
            o = treesitter {
              a = [ "@block.outer" "@conditional.outer" "@loop.outer" ];
              i = [ "@block.inner" "@conditional.inner" "@loop.inner" ];
            };
            f = treesitter { a = "@function.outer"; i = "@function.inner"; };
            c = treesitter { a = "@class.outer"; i = "@class.inner"; };
            t = [ "<([%p%w]-)%f[^<%w][^<>]->.-</%1>" "^<.->().*()</[^/]->$" ];
            d = [ "%f[%d]%d+" ];
            e = [
              [
                "%u[%l%d]+%f[^%l%d]"
                "%f[%S][%l%d]+%f[^%l%d]"
                "%f[%P][%l%d]+%f[^%l%d]"
                "^[%l%d]+%f[^%l%d]"
              ]
              "^().*()$"
            ];
            g = mkRaw ''require("cipher.mini").ai_buffer'';
            u = mkRaw "${genSpec}.function_call()";
            U = mkRaw ''${genSpec}.function_call({ name_pattern = "[%w_]" })'';
          };
        };
        align = { };
        icons = { };
        files = { };
        snippets = {
          snippets = {
            __unkeyed-1.__raw =
              lib.mkIf config.plugins.friendly-snippets.enable # Lua
                "require('mini.snippets').gen_loader.from_file('${config.plugins.friendly-snippets.package}/snippets/global.json')";
            __unkeyed-2.__raw = "require('mini.snippets').gen_loader.from_lang()";
          };
        };
      };
    };

    which-key.settings.spec = textObjectLabels;
  };

  # Not a `modules` entry, because the wrapper calls setup itself and then
  # replaces `MiniPairs.open`.
  extraConfigLua = ''
    require("cipher.mini").pairs(${toLuaObject pairs})
  '';
}
