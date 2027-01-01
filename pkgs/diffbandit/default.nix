{
  lib,
  stdenv,
  rustPlatform,
  installShellFiles,
  git,
  src,
}:
# The diffbandit command and libdiffbandit_ffi, the library diffbandit.nvim
# loads. Upstream ignores its Cargo.lock, so one is kept here. If a build says
# it is out of date, run `cargo generate-lockfile` in a checkout and copy it.
rustPlatform.buildRustPackage {
  pname = "diffbandit";
  version = (lib.importTOML "${src}/Cargo.toml").workspace.package.version;
  inherit src;

  cargoLock.lockFile = ./Cargo.lock;
  # A test writes a fake gh script, and Linux builds have no /usr/bin/env.
  postPatch = ''
    ln -s ${./Cargo.lock} Cargo.lock
    substituteInPlace crates/diffbandit-tui/src/app.rs \
      --replace-fail '#!/usr/bin/env bash' '#!${stdenv.shell}'
  '';

  nativeBuildInputs = [ installShellFiles ];
  nativeCheckInputs = [ git ];
  preCheck = "export HOME=$TMPDIR";

  postInstall = ''
    ln -s diffbandit $out/bin/git-diffbandit
  ''
  + lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd diffbandit \
      --bash <($out/bin/diffbandit completions bash) \
      --fish <($out/bin/diffbandit completions fish) \
      --zsh <($out/bin/diffbandit completions zsh)
  '';

  meta = {
    description = "Terminal diff viewer, merge tool and Git workbench";
    homepage = "https://github.com/CoreyKaylor/diffbandit";
    license = lib.licenses.asl20;
    mainProgram = "diffbandit";
  };
}
