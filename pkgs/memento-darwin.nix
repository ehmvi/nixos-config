# memento sur sommei : lecteur video base sur mpv pour apprendre le japonais
# (sous-titres cliquables, dictionnaires yomichan, cartes anki).
# pas de cask homebrew et le paquet nixpkgs est linux seulement : on prend le
# .zip arm64 officiel. meme version que pkgs.memento, qui sert games.
# nix-darwin lie le bundle dans /Applications/Nix Apps.
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "memento";
  version = "2.1.0";

  src = fetchurl {
    url = "https://github.com/ripose-jp/Memento/releases/download/v${finalAttrs.version}/Memento_macOS_arm64.zip";
    hash = "sha256-bAYtCxUYJ52ATxp8ahQt3xUTFhU6Be81IA/5w7vghGc=";
  };

  nativeBuildInputs = [ unzip ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # le bundle est signe : ne rien reecrire dedans
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/Applications $out/bin
    cp -R Memento.app $out/Applications/
    ln -s $out/Applications/Memento.app/Contents/MacOS/Memento $out/bin/memento

    runHook postInstall
  '';

  meta = {
    description = "Mpv-based video player for studying Japanese";
    homepage = "https://github.com/ripose-jp/Memento";
    license = lib.licenses.gpl2Plus;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "memento";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
