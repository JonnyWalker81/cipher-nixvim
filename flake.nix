{
  description = "A nixvim configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixvim.url = "github:nix-community/nixvim";
    # flake-parts.url = "github:hercules-ci/flake-parts";
    flake-utils.url = "github:numtide/flake-utils";

    # Neovim nightly (master), used as nixvim's package in config/package.nix.
    # Deliberately not following our nixpkgs: nightly needs dependencies a
    # release nixpkgs may not have yet (e.g. libghostty-vt), and the overlay's
    # own pin is the one its CI builds against (and caches on
    # nix-community.cachix.org).
    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";

    # Not in nixpkgs; built in config/plugins/ai/rex-relay.nix.
    rex-relay = {
      url = "github:crierr/rex-relay.nvim";
      flake = false;
    };

    # nixpkgs-unstable has no guh-nvim; built in config/plugins/git/guh.nix.
    guh = {
      url = "github:justinmk/guh.nvim";
      flake = false;
    };

    # Not in the nixpkgs that nixos-config pins; built in
    # config/plugins/git/diffbandit.nix.
    diffbandit-nvim = {
      url = "github:CoreyKaylor/diffbandit.nvim";
      flake = false;
    };

    # Its command-line twin and native diff library; built in pkgs/diffbandit.
    # Update both together: the library's ABI version has to suit the plugin.
    diffbandit = {
      url = "github:CoreyKaylor/diffbandit";
      flake = false;
    };

  };

  outputs =
    {
      nixvim,
      flake-utils,
      nixpkgs,
      self,
      ...
    }@inputs:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        overlays = [
          # inputs.neovim-nightly-overlay.overlays.default
          # Fix lualine luarocks hash mismatch by using git source directly
          (final: prev: {
            vimPlugins = prev.vimPlugins // {
              lualine-nvim = prev.vimUtils.buildVimPlugin {
                pname = "lualine.nvim";
                version = "2024-08-12";
                src = prev.fetchFromGitHub {
                  owner = "nvim-lualine";
                  repo = "lualine.nvim";
                  rev = "0a5a66803c7407767b799067986b4dc3036e1983";
                  sha256 = "sha256-WcH2dWdRDgMkwBQhcgT+Z/ArMdm+VbRhmQftx4t2kNI=";
                };
                meta.homepage = "https://github.com/nvim-lualine/lualine.nvim/";
              };
            };
          })
          # hmts.nvim 1.3.0 still assumes treesitter predicate handlers get a single
          # TSNode per capture. Neovim 0.12 dropped the `all` option from
          # add_{predicate,directive}, so they now always get a list of nodes, and
          # every .nix buffer errors out with "attempt to call method 'parent'".
          (final: prev: {
            vimPlugins = prev.vimPlugins // {
              hmts-nvim = prev.vimPlugins.hmts-nvim.overrideAttrs (old: {
                patches = (old.patches or [ ]) ++ [
                  ./patches/hmts-nvim-neovim-0.12-node-lists.patch
                ];
              });
            };
          })
        ];
        nixvimLib = nixvim.lib.${system};
        pkgs = import nixpkgs {
          inherit system overlays;
          config.allowUnfree = true;
        };
        nixvim' = nixvim.legacyPackages.${system};
        nixvimModule = {
          inherit pkgs; # or alternatively, set `pkgs`
          module = import ./config; # import the module directly
          # You can use `extraSpecialArgs` to pass additional arguments to your module files
          extraSpecialArgs = {
            # inherit (inputs) foo;
            inherit inputs self;
          } // import ./lib { inherit pkgs; };
        };
        nvim = nixvim'.makeNixvimWithModule nixvimModule;

      in
      {
        checks = {
          # Run `nix flake check .` to verify that your config is not broken
          default = nixvimLib.check.mkTestDerivationFromNixvimModule nixvimModule;
        };

        packages = {
          # Lets you run `nix run .` to start nixvim
          default = nvim;
          # The diffbandit command, which nixos-config installs.
          diffbandit = pkgs.callPackage ./pkgs/diffbandit { src = inputs.diffbandit; };
        };
      }
    );
}
