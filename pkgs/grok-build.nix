# grok build : agent de code en terminal (grok). build "unified" de x.ai, celle
# que donne la page x.ai/build (cli/unified/install.sh). binaire unique : statique
# sur linux, signe sur macos, rien a patcher. le meme fichier sert games et sommei.
# l'installeur amont l'appelle agent-host et le lie sous grok et agent ; argv[0]
# ne change que le nom affiche dans l'aide.
# l'auto-update ecrirait dans ~/.grok sans toucher au store : coupe par
# GROK_DISABLE_AUTOUPDATER. `just update` passe version et hashes a la derniere
# release (just bump-grok-build).
{
  lib,
  stdenv,
  fetchurl,
  installShellFiles,
  makeBinaryWrapper,
}:

let
  version = "2.0.13";
  # sha256 publies a cote de chaque binaire (agent-host-<version>-<plateforme>.sha256)
  sources = {
    x86_64-linux = {
      platform = "linux-x86_64";
      hash = "sha256-H3u1QF+PI8yqMG8DM7XyMg7b02F39pVL77Ujb21Zh50=";
    };
    aarch64-darwin = {
      platform = "macos-aarch64";
      hash = "sha256-8y5XPfzEMgE9cr+6LxhZmQQHYMoqFgm7rnKmP1mZIao=";
    };
  };
  source =
    sources.${stdenv.hostPlatform.system}
      or (throw "grok-build : pas de binaire pour ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "grok-build";
  inherit version;

  src = fetchurl {
    url = "https://x.ai/cli/unified/agent-host-${version}-${source.platform}";
    inherit (source) hash;
  };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # le binaire macos est signe : strip ou patch casseraient la signature
  dontStrip = true;
  dontPatchELF = true;

  nativeBuildInputs = [
    installShellFiles
    makeBinaryWrapper
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 $src $out/libexec/grok-build/agent-host
    # --inherit-argv0 : `agent` reste `agent` dans l'aide
    makeBinaryWrapper $out/libexec/grok-build/agent-host $out/bin/grok \
      --inherit-argv0 \
      --set-default GROK_DISABLE_AUTOUPDATER 1
    ln -s grok $out/bin/agent

    runHook postInstall
  '';

  # `grok completions` cree ~/.grok : HOME temporaire pendant le build
  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    export HOME=$(mktemp -d)
    installShellCompletion --cmd grok \
      --bash <($out/bin/grok completions bash) \
      --zsh <($out/bin/grok completions zsh) \
      --fish <($out/bin/grok completions fish)
  '';

  meta = {
    description = "Grok Build, xAI's coding agent for the terminal";
    homepage = "https://x.ai/build";
    license = lib.licenses.unfree;
    platforms = builtins.attrNames sources;
    mainProgram = "grok";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
