{ inputs, ... }:
{
  # Declarative PipeWire patchbay: GPU graph editor plus `tuyau` CLI.
  flake.modules.homeManager.tuyau =
    { pkgs, ... }:
    {
      imports = [ inputs.tuyau.homeManagerModules.default ];
      programs.tuyau = {
        enable = true;
        # The pinned release binary (with its desktop entry and icon) instead of
        # the input's from-source Rust build.
        package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.tuyau;
        # User service running `tuyau watch`, started with PipeWire at login.
        service.enable = true;
      };
    };
}
