{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  fetchurl,
  makeWrapper,
  nodejs_24,
  packageUpdater,
}:

buildNpmPackage (finalAttrs: {
  pname = "codeburn";
  version = "0.9.24";
  nodejs = nodejs_24;

  # Keep the tagged source tree for its lockfile and use the published npm
  # artifact for the CLI and dashboard bundle.
  src = fetchFromGitHub {
    owner = "getagentseal";
    repo = "codeburn";
    rev = "v${finalAttrs.version}";
    hash = "sha256-opz1jon0MTPy8dCgQ2Ar4mG/PET7XD2PjLgwlle+RB8=";
  };

  passthru = {
    sources.npm-artifact = fetchurl {
      url = "https://registry.npmjs.org/codeburn/-/codeburn-${finalAttrs.version}.tgz";
      hash = "sha512-jK5T46Mh1TSEns6mABZFdYh96oZH6QukZ+ueYYzUk8YuMF8dzLNDeHnIAlE3AlaI0QiSq0E9Dl8IPW2H+EkU2Q==";
    };
    # The npm `latest` tag names the release; nix-update also refreshes npmDepsHash.
    updateScript = packageUpdater.script {
      attr = "codeburn";
      file = ./default.nix;
      latestVersion = "curl -fsS https://registry.npmjs.org/codeburn/latest | jq -r .version";
    };
  };

  npmDepsHash = "sha256-VQ7+SvDDr83tZCj53kiBFHoUx7syBFvRzgPmOJoOvDg=";
  npmInstallFlags = [ "--omit=dev" ];
  dontNpmBuild = true;

  installPhase = ''
    runHook preInstall

    packageDirectory="$out/lib/node_modules/codeburn"
    mkdir -p "$packageDirectory"
    tar -xzf "${finalAttrs.passthru.sources.npm-artifact}" --strip-components=1 -C "$packageDirectory"
    cp -r node_modules "$packageDirectory/node_modules"

    makeWrapper ${lib.getExe nodejs_24} "$out/bin/codeburn" \
      --add-flags "$packageDirectory/dist/cli.js"

    runHook postInstall
  '';

  meta = {
    description = "Local-first CLI and MCP server for analyzing AI coding-agent spend";
    homepage = "https://github.com/getagentseal/codeburn";
    changelog = "https://github.com/getagentseal/codeburn/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "codeburn";
    platforms = [
      "aarch64-darwin"
      "x86_64-linux"
    ];
  };
})
