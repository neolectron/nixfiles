{ inputs, ... }:
{
  # Unit tests for the update-pins runner and the shared package updater.
  flake.checks.x86_64-linux.update-pins =
    let
      pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
    in
    pkgs.runCommand "update-pins-tests"
      {
        nativeBuildInputs = [
          pkgs.bash
          pkgs.bun
          pkgs.gnugrep
          pkgs.jq
          pkgs.nix
        ];
      }
      ''
        export HOME="$TMPDIR/home"
        export NIX_CONFIG="experimental-features = nix-command flakes"
        export UPDATE_PINS_REPO_ROOT="$TMPDIR/repo"
        mkdir -p "$HOME" "$UPDATE_PINS_REPO_ROOT/scripts" "$TMPDIR/package-updater"
        cp ${../../scripts/update-pins.ts} "$UPDATE_PINS_REPO_ROOT/scripts/update-pins.ts"
        cp ${../../scripts/update-pins.test.ts} "$UPDATE_PINS_REPO_ROOT/scripts/update-pins.test.ts"
        cp ${../../packages/package-updater/update-package.ts} "$TMPDIR/package-updater/update-package.ts"
        cp ${../../packages/package-updater/update-package.test.ts} "$TMPDIR/package-updater/update-package.test.ts"

        bun test "$UPDATE_PINS_REPO_ROOT/scripts/update-pins.test.ts"
        bun test "$TMPDIR/package-updater/update-package.test.ts"

        touch "$out"
      '';
}
