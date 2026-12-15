{ inputs, pkgs, ... }:
{
  # Neovim nightly: master (0.14-dev) from the neovim-nightly-overlay input,
  # pinned in flake.lock. `nix flake update neovim-nightly-overlay` moves it
  # to a newer nightly. Only nixvim's Neovim changes: applying the overlay
  # instead would replace pkgs.neovim-unwrapped and rebuild every plugin.
  # The overlay has no x86_64-darwin build, so that system keeps the release.
  #
  # doCheck = false: the overlay runs Neovim's treesitter functional tests at
  # build time, and on master f6ee388 (2026-12-14) "treesitter foldexpr
  # detects a new parser and refreshes folds" fails on aarch64-darwin every
  # run. Upstream's tests shouldn't gate installing a nightly here; drop this
  # once a later nightly passes.
  package =
    let
      nightly = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system} or { };
    in
    if nightly ? default then
      nightly.default.overrideAttrs { doCheck = false; }
    else
      pkgs.neovim-unwrapped;
}
