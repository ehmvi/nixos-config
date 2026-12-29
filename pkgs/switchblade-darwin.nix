# switchblade sur sommei : lanceur clavier natif (anomaly, ecrit en blood),
# .zip arm64 officiel (pas de cask homebrew).
# nix-darwin lie le bundle dans /Applications/Nix Apps.
# `just update` avance version et hash via `just bump-release`.
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "switchblade";
  version = "0.1.1";

  src = fetchurl {
    url = "https://github.com/anomalyco/switchblade/releases/download/v${finalAttrs.version}/Switchblade-${finalAttrs.version}-macos-arm64.zip";
    hash = "sha256-434HYi+LkRVXhSsMqeOOEnfbDp7oXHED5Heum79MHQQ=";
  };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # le bundle est signe et notarise : ne rien reecrire dedans
  dontFixup = true;

  nativeBuildInputs = [ unzip ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/Applications $out/bin
    unzip -q $src -d $out/Applications
    ln -s $out/Applications/Switchblade.app/Contents/MacOS/switchblade $out/bin/switchblade

    runHook postInstall
  '';

  meta = {
    description = "Native keyboard launcher for macOS, Windows, and Linux";
    homepage = "https://anoma.ly/switchblade/";
    license = lib.licenses.mit;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "switchblade";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
