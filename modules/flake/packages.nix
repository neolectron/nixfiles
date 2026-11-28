{ inputs, ... }:
{
  flake.packages.x86_64-linux =
    let
      pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
      # Shared nix-update wrapper behind every pinned package's passthru.updateScript.
      packageUpdater = pkgs.callPackage ../../packages/package-updater {
        inherit (inputs.nix-update.packages.x86_64-linux) nix-update;
      };
    in
    {
      package-updater = packageUpdater;

      ast-outline = pkgs.callPackage ../../packages/ast-outline { };

      calldiff = pkgs.callPackage ../../packages/calldiff { };

      codeburn = pkgs.callPackage ../../packages/codeburn { inherit packageUpdater; };

      droidcam-client = pkgs.callPackage ../../packages/droidcam-client { inherit packageUpdater; };

      humanlayer-cli = pkgs.callPackage ../../packages/humanlayer-cli { inherit packageUpdater; };

      node-global-packages = pkgs.callPackage ../../packages/node-global-packages { };

      opencode-v2 = pkgs.callPackage ../../packages/opencode-v2 { inherit packageUpdater; };

      opencodex = pkgs.callPackage ../../packages/opencodex { };

      tuyau = pkgs.callPackage ../../packages/tuyau { inherit packageUpdater; };

      vtask = pkgs.callPackage ../../packages/vtask { };

      wifi-audio-streaming = pkgs.callPackage ../../packages/wifi-audio-streaming {
        inherit packageUpdater;
      };
    };
}
