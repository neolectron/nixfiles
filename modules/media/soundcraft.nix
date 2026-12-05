{ ... }:
{
  flake.modules.homeManager.soundcraft =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.soundcraft ];
    };
}
