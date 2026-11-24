{ ... }:
{
  # Tools to inspect the machine's hardware (RAM slots, BIOS, board...)
  flake.modules.nixos.hardware-diagnostics =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        dmidecode
      ];
    };
}
