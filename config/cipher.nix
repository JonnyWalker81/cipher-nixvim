{ lib, ... }:
let
  modules = [
    "root"
    "format"
    "lsp"
    "lint"
    "mini"
    "cmp"
    "lualine"
    "treesitter"
    "pr"
    "diffbandit"
    "neorex"
    "find_file"
    "buffers"
    "worktrees"
  ];

  fn = args: body: lib.nixvim.mkRaw "function(${args}) ${body} end";
in
{
  extraFiles = lib.listToAttrs (
    map (name: {
      name = "lua/cipher/${name}.lua";
      value.source = ./lua/cipher/${name}.lua;
    }) modules
  );

  autoGroups = {
    cipher_root_cache.clear = true;
    cipher_format.clear = true;
  };

  autoCmd = [
    {
      group = "cipher_root_cache";
      event = [
        "LspAttach"
        "BufWritePost"
        "DirChanged"
        "BufEnter"
      ];
      callback = fn "event" ''require("cipher.root").cache[event.buf] = nil'';
    }
    {
      group = "cipher_format";
      event = "BufWritePre";
      callback = fn "event" ''require("cipher.format").format({ buf = event.buf })'';
    }
  ];

  userCommands = {
    CipherRoot = {
      command = fn "" ''require("cipher.root").info()'';
      desc = "Project roots for the current buffer";
    };
    CipherFormat = {
      command = fn "" ''require("cipher.format").format({ force = true })'';
      desc = "Format selection or buffer";
    };
    CipherFormatInfo = {
      command = fn "" ''require("cipher.format").info()'';
      desc = "Show info about the formatters for the current buffer";
    };
  };
}
