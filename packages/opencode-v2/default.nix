{
  fetchurl,
  lib,
  packageUpdater,
  makeBinaryWrapper,
  ripgrep,
  stdenvNoCC,
  wayland,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode-v2";
  version = "2.5.1";

  src = fetchurl {
    url = "https://registry.npmjs.org/@opencode/cli-linux-x64/-/cli-linux-x64-${finalAttrs.version}.tgz";
    hash = "sha256-FhnSJyoUMbL+NASmMNkWs1iXmvJN6Qix7fAQSPhJ4wg=";
  };

  # Patching the Bun executable strips its embedded OpenCode payload.
  # frostbit's nix-ld runs the upstream binary unchanged.
  nativeBuildInputs = [ makeBinaryWrapper ];

  unpackPhase = ''
    runHook preUnpack
    tar -xzf "$src"
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 package/bin/opencode "$out/bin/opencode"
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/opencode" \
      --prefix PATH : ${lib.makeBinPath [ ripgrep ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ wayland ]}
  '';

  # opencode.ai's update API names the release; nix-update re-hashes the npm tarball.
  passthru.updateScript = packageUpdater.script {
    attr = "opencode-v2";
    file = ./default.nix;
    latestVersion = "curl -fsS https://opencode.ai/update/api/latest/cli/npm | jq -r .version";
  };

  meta = {
    description = "OpenCode 2 AI coding agent";
    homepage = "https://opencode.ai/v2";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode";
  };
})
