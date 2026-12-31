{ pkgs, inputs, ... }:
{
  # rex-relay.nvim: send file:line references and review comments to a CLI
  # agent (Claude Code, Pi, OpenCode, ...) in another pane of the same Rex
  # session, through the `rex` CLI. Its default <leader>a prefix collides with
  # claudecode.nix (ac, ad, as), so its keys live under <leader>r instead.
  # :Relay works outside these keys; :checkhealth rex-relay lists the agents.
  extraPlugins = [
    (pkgs.vimUtils.buildVimPlugin {
      name = "rex-relay.nvim";
      src = inputs.rex-relay;
    })
  ];

  extraConfigLua = ''
    require("rex-relay").setup({ prefix = "<leader>r" })
    require("cipher.neorex").relay()
    require("cipher.diffbandit").relay()
  '';

  plugins.which-key.settings.spec = [
    {
      __unkeyed-1 = "<leader>r";
      group = "relay (rex agent)";
      mode = [ "n" "x" ];
    }
  ];
}
