# darkline sur sommei : app bureau universelle (.zip) et cli arm64 (.tar.gz)
# du service de releases d'anomaly (pas de cask homebrew). meme version que
# darkline.nix, qui prend le .deb sur games.
# nix-darwin lie le bundle dans /Applications/Nix Apps.
# `just update` avance version et sha256 via `just bump-darkline`.
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

let
  version = "1.5.11";
  appSha256 = "53aad9474cdc1f32007e68ddea47983891673572b36395c8bc54bc9c0a54c993";
  cliSha256 = "9fe5c097cc1cd7d4f0bd2eca6c0da7d90d70458fc10840e08f1293661b26d0cf";

  appZip = fetchurl {
    url = "https://anoma.ly/release/darkline/files/${appSha256}/Darkline-${version}-macos-universal.zip";
    sha256 = appSha256;
  };

  cliTar = fetchurl {
    url = "https://anoma.ly/release/darkline/files/${cliSha256}/darkline-${version}-darwin-arm64.tar.gz";
    sha256 = cliSha256;
  };
in
stdenvNoCC.mkDerivation {
  pname = "darkline";
  inherit version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # le bundle et la cli sont signes et notarises : ne rien reecrire dedans
  dontFixup = true;

  nativeBuildInputs = [ unzip ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/Applications $out/bin
    unzip -q ${appZip} -d $out/Applications
    tar -xzf ${cliTar} -C $out/bin darkline
    chmod 755 $out/bin/darkline

    runHook postInstall
  '';

  meta = {
    description = "Native PDF reader and editor";
    homepage = "https://anoma.ly/darkline";
    license = with lib.licenses; [
      mit
      asl20
    ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "darkline";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
