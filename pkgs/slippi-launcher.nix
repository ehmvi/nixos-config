{
  lib,
  appimageTools,
  curl,
  fetchurl,
}:

let
  pname = "slippi-launcher";
  version = "2.15.2";
  src = fetchurl {
    url = "https://github.com/project-slippi/slippi-launcher/releases/download/v${version}/Slippi-Launcher-${version}-x86_64.AppImage";
    hash = "sha256-Gq4JuCrKfdUd0Qmc6QslIDncEFCfFwjt1VAekXiZHJY=";
  };
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Les AppImages Dolphin lancées par Slippi cherchent CURL_OPENSSL_4,
  # mais appimage-run leur fournit la variante GnuTLS dans /usr/lib.
  profile = ''
    export LD_PRELOAD="${lib.getLib curl}/lib/libcurl.so.4''${LD_PRELOAD:+:$LD_PRELOAD}"
  '';

  extraInstallCommands = ''
    install -Dm644 ${contents}/slippi-launcher.desktop $out/share/applications/slippi-launcher.desktop
    substituteInPlace $out/share/applications/slippi-launcher.desktop \
      --replace-fail 'Exec=AppRun --no-sandbox' 'Exec=slippi-launcher'
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "Play Super Smash Bros. Melee online and watch Slippi replays";
    homepage = "https://slippi.gg/";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
