{
  lib,
  buildFHSEnv,
  fetchurl,
  packageUpdater,
  stdenvNoCC,
}:

let
  unwrapped = stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "humanlayer-cli-unwrapped";
    version = "0.31.155";

    src = fetchurl {
      url = "https://registry.npmjs.org/@humanlayer/cli-linux-x64/-/cli-linux-x64-${finalAttrs.version}.tgz";
      hash = "sha512-PzLpEhXxNbxfGJlq6o+Bs6aJ4A6TALRHq1lofRUwCQpPILyOYKgsW4D+iOwjZB7IBSxTidPtXi2QcgntxqEpAg==";
    };

    sourceRoot = "package";
    dontBuild = true;

    installPhase = ''
      install -Dm755 bin/humanlayer "$out/bin/humanlayer"
    '';
  });
in
buildFHSEnv {
  name = "humanlayer";
  runScript = "${unwrapped}/bin/humanlayer";
  targetPkgs = pkgs: [ pkgs.glibc ];

  # nix-update reads the version and tarball through these; npm `latest` names the release.
  passthru = {
    inherit (unwrapped) version src;
    updateScript = packageUpdater.script {
      attr = "humanlayer-cli";
      file = ./default.nix;
      latestVersion = "curl -fsS https://registry.npmjs.org/@humanlayer/cli-linux-x64/latest | jq -r .version";
    };
  };

  meta = {
    description = "HumanLayer CLI for daemon management and authentication";
    homepage = "https://docs.humanlayer.com/";
    changelog = "https://docs.humanlayer.com/release-notes";
    license = lib.licenses.asl20;
    mainProgram = "humanlayer";
    platforms = [ "x86_64-linux" ];
  };
}
