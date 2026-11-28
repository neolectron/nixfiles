{
  appimageTools ? null,
  fetchurl,
  lib,
  stdenvNoCC,
  packageUpdater,
}:

let
  # Release tags drop the patch component (v1.2) while asset names pad it (1.2.0).
  version = "1.2";
  assetVersion = lib.versions.pad 3 version;

  # Release asset suffix and hash for each supported platform.
  artifacts = {
    "x86_64-linux" = {
      suffix = "-linux-x86_64.AppImage";
      hash = "sha256-T1CkDdHWLjInuRxsKzE0TfQSphAEvl5R1z3UAVh6TcY=";
    };
  };

  # Every platform's fetch, so one host can refresh all hashes.
  sources = lib.mapAttrs (
    _system: artifact:
    fetchurl {
      url = "https://github.com/marcomorosi06/WiFiAudioStreaming-Desktop/releases/download/v${version}/WiFi-Audio-Streaming-${assetVersion}${artifact.suffix}";
      inherit (artifact) hash;
    }
  ) artifacts;

  finalAttrs = {
    pname = "wifi-audio-streaming";
    inherit version;

    src = sources.${stdenvNoCC.hostPlatform.system};

    passthru = {
      inherit sources;
      updateScript = packageUpdater.script {
        attr = "wifi-audio-streaming";
        file = ./default.nix;
        nixUpdateArgs = [ "--use-github-releases" ];
      };
    };

    meta = {
      description = "Stream audio between devices over a local network";
      homepage = "https://github.com/marcomorosi06/WiFiAudioStreaming-Desktop";
      changelog = "https://github.com/marcomorosi06/WiFiAudioStreaming-Desktop/releases/tag/v${version}";
      license = lib.licenses.eupl12;
      mainProgram = "wifi-audio-streaming";
      platforms = builtins.attrNames artifacts;
    };
  };
in
appimageTools.wrapType2 (
  finalAttrs
  // {
    # The bundled Java AWT runtime uses X11. Its GTK tray helper crashes when
    # GTK selects Wayland independently of AWT.
    profile = ''
      export GDK_BACKEND=x11
    '';

    extraPkgs = pkgs: [
      pkgs.libsecret
      pkgs.libpulseaudio
      pkgs.libappindicator-gtk3
    ];
  }
)
