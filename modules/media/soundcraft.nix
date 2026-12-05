{ ... }:
{
  flake.modules.homeManager.soundcraft =
    { pkgs, lib, ... }:
    {
      home.packages = [ pkgs.soundcraft ];

      # Override the upstream desktop ID so launchers show one entry, with MCP enabled.
      xdg.dataFile."applications/ai.storyteller.soundcraft.desktop".source =
        pkgs.runCommandLocal "soundcraft-mcp.desktop" { } ''
          substitute ${pkgs.soundcraft}/share/applications/ai.storyteller.soundcraft.desktop $out \
            --replace-fail 'Exec=soundcraft %F' 'Exec=${lib.getExe pkgs.soundcraft} --control 7801 %F'
        '';
    };
}
