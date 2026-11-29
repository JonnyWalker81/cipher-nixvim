{
  lib,
  config,
  ...
}:
{
  imports = [
    ./theme

    ./ai/copilot.nix
    ./ai/supermaven.nix

    ./completion/blink.nix
    ./completion/friendly-snippets.nix
    ./completion/lspkind.nix

    ./util/dadbod.nix

    ./ui/bufferline.nix
    ./ui/lualine.nix
    ./ui/general.nix
    ./ui/alpha.nix
    ./ui/colorizer.nix

    ./git/blame.nix
    ./git/gitsigns.nix
    ./git/octo.nix
    ./git/neogit.nix

    ./editor/flash.nix
    ./editor/harpoon.nix
    ./editor/lzn.nix
    ./editor/whichkey.nix
    ./editor/yazi.nix
    ./editor/oil.nix
    ./editor/spider.nix
    ./editor/yanky.nix
    ./editor/wordmotion.nix
    ./editor/overseer.nix

    ./mini

    ./treesitter/treesitter.nix
    ./treesitter/treesitter-textobjects.nix

    ./lsp/trouble.nix
    ./lsp/lsp.nix
    ./lsp/conform.nix
    ./lsp/native-lsp-ui.nix

    ./lang/go.nix
    ./lang/hcl.nix
    ./lang/json.nix
    ./lang/nix.nix
    ./lang/ocaml.nix
    ./lang/odin.nix
    ./lang/rust-no-test.nix
    ./lang/shell.nix
    ./lang/terraform.nix
    ./lang/typescript.nix
    ./lang/yaml.nix
    ./lang/zig.nix

    ./snacks
  ];

  colorschemes.enable = lib.mkDefault true;
}
