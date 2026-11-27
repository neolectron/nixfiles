{
  inputs = {
    # Frameworks
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Niri is built with the host packages by its NixOS module.
    niri.url = "github:sodiboo/niri-flake";
    # Noctalia loads the host Mesa driver into its process; its glibc must match.
    noctalia = {
      url = "github:noctalia-dev/noctalia/v5.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Vicinae and Spotifast come from nixpkgs (prebuilt, host Mesa). The
    # extensions flake only uses Vicinae's build helpers, not the app.
    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nixvim - Neovim configuration framework
    # Note: Not using follows as recommended by nixvim docs for compatibility
    nixvim = {
      url = "github:nix-community/nixvim";
    };

    codex-desktop-linux = {
      url = "github:ilysenko/codex-desktop-linux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Stream Deck Studio; built with the host packages for its native HID addons.
    systemcontrol = {
      url = "github:neolectron/systemcontrol";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # PipeWire patchbay; its GPU editor loads the host Mesa driver.
    tuyau = {
      url = "github:Vincent-HD/tuyau";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zerofetch = {
      url = "github:peachey2k2/0fetch";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.flake-parts.flakeModules.modules
        inputs.home-manager.flakeModules.home-manager
        (inputs.import-tree ./modules)
        (inputs.import-tree ./hosts)
      ];
    };
}
