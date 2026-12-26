# tern sur sommei : Tern.app arm64 (.zip) du service de builds de stencil, meme
# version que tern.nix (games). sha256 tire du manifeste signe de la release.
# nix-darwin lie le bundle dans /Applications/Nix Apps ; tern n'y installe pas
# son lien `tern` (bundle dans /nix/store), d'ou $out/bin.
# `just bump-tern` avance la version.
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

let
  version = "1.0.4";
  build = "20261224-172401-9f6b5a5";
  sha256 = "b3df86e8678644b778616c81df1f5e759b4102a10275d721f3b8075552ef63bf";
in
stdenvNoCC.mkDerivation {
  pname = "tern";
  inherit version;

  src = fetchurl {
    url = "https://dl.stencil.so/builds/tern/${build}/Tern-${version}-macos-arm64.zip";
    inherit sha256;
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
    ln -s $out/Applications/Tern.app/Contents/MacOS/tern $out/bin/tern

    runHook postInstall
  '';

  meta = {
    description = "Native multiplexing terminal with a persistent session daemon";
    homepage = "https://stencil.so/tern";
    license = lib.licenses.mit;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "tern";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
