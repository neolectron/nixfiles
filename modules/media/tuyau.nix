{ inputs, ... }:
{
  # Declarative PipeWire patchbay: GPU graph editor plus `tuyau` CLI.
  flake.modules.homeManager.tuyau =
    { config, lib, ... }:
    {
      imports = [ inputs.tuyau.homeManagerModules.default ];
      programs.tuyau.enable = true;

      # Upstream ships no desktop file; this one puts the editor in launchers.
      xdg.desktopEntries.tuyau = {
        name = "tuyau";
        genericName = "PipeWire Patchbay";
        comment = "Wire PipeWire nodes in a graph editor";
        exec = lib.getExe config.programs.tuyau.package;
        icon = "${inputs.tuyau}/assets/icon.svg";
        terminal = false;
        categories = [
          "AudioVideo"
          "Audio"
          "Mixer"
        ];
      };
    };
}
