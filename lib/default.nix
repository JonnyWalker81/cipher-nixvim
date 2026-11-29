{ pkgs, ... }:
{
  icons = import ./icons.nix;

  keymap = {
    # Mirrors LazyVim.safe_keymap_set, which makes every map silent and non-recursive.
    map = mode: key: action: options: {
      inherit mode key action;
      options = {
        silent = true;
      }
      // options;
    };

    fn = body: { __raw = "function() ${body} end"; };
  };

  # To add packages from from inputs
  mkPkgs = name: src: pkgs.vimUtils.buildVimPlugin { inherit name src; };
}
