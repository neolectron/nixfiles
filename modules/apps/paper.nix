{ ... }:
{
  # Paper (https://paper.design) desktop app, which also serves Paper's MCP.
  # Not in nixpkgs. The download URL always serves the latest build: to update,
  # bump `version` and replace `hash` (`nix store prefetch-file <url>`).
  flake.modules.homeManager.paper =
    { pkgs, ... }:
    let
      pname = "paper-desktop";
      version = "0.5.19";

      src = pkgs.fetchurl {
        url = "https://download.paper.design/linux/appImage/x64";
        name = "${pname}-${version}.AppImage";
        hash = "sha256-YKZUYnYHCJ8ARLLPjEY20bAZ2Qdx0PrsrteDdLJa4Es=";
      };

      extracted = pkgs.appimageTools.extract { inherit pname version src; };

      paper = pkgs.appimageTools.wrapType2 {
        inherit pname version src;
        extraInstallCommands = ''
          mkdir -p $out/share
          cp -r ${extracted}/usr/share/icons $out/share/
        '';
      };
    in
    {
      home.packages = [ paper ];

      # Vicinae indexes ~/.local/share/applications only; use an absolute Exec path.
      home.file.".local/share/applications/paper-desktop.desktop".text = ''
        [Desktop Entry]
        Name=Paper
        Comment=Paper Desktop
        Exec=${paper}/bin/paper-desktop %U
        Icon=${extracted}/usr/share/icons/hicolor/512x512/apps/paper-desktop.png
        StartupWMClass=Paper
        MimeType=x-scheme-handler/paper;x-scheme-handler/paper-dev;
        Categories=Graphics;Utility;
        Terminal=false
        Type=Application
      '';

      xdg.mimeApps.enable = true;
      xdg.mimeApps.defaultApplications = {
        "x-scheme-handler/paper" = [ "paper-desktop.desktop" ];
        "x-scheme-handler/paper-dev" = [ "paper-desktop.desktop" ];
      };
    };
}
