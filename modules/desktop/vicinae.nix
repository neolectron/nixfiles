{ inputs, ... }:
{
  # Vicinae comes from nixpkgs: Hydra prebuilds it against the host Mesa,
  # whereas the upstream flake rebuilds it from source on every update.
  flake.modules.homeManager.vicinae =
    { pkgs, ... }:
    {
      programs.vicinae = {
        enable = true;
        # Keep settings.json writable: Vicinae saves GUI changes there.
        mutableSettings = true;
        systemd = {
          enable = true;
          autoStart = true;
        };
        settings = {
          telemetry.system_info = false;
        };
        extensions = with inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
          nix
        ];
      };

      systemd.user.services.vicinae.Service.Environment = [ "USE_LAYER_SHELL=1" ];
    };
}
