# tern (stencil labs) : terminal multiplexeur natif en rust, avec session daemon
# et blocs (editeur, fichiers, navigateur, agents). archive officielle du service
# de builds de stencil ; sha256 tire du manifeste signe de la release.
# sommei prend tern-darwin.nix.
# tern ne s'integre pas au bureau depuis /nix/store et ne peut pas s'y mettre a
# jour : registerPhase ecrit l'entree .desktop et les icones dans $out, et
# `just bump-tern` avance la version.
# les bibliotheques graphiques, audio et web sont chargees par dlopen, d'ou
# runtimeDependencies (patchees dans le runpath par autoPatchelfHook).
{
  lib,
  stdenv,
  fetchurl,
  addDriverRunpath,
  alsa-lib,
  autoPatchelfHook,
  libglvnd,
  libpulseaudio,
  libxcb,
  libxkbcommon,
  linux-pam,
  pipewire,
  vulkan-loader,
  wayland,
  webkitgtk_4_1,
}:

let
  version = "1.0.0";
  build = "20261220-103148-02e75c1";
  sha256 = "d939da715c2c45a9597a7b454c96576b98961cf389f4c9cb4d1540fcbaab9443";
in
stdenv.mkDerivation {
  pname = "tern";
  inherit version;

  src = fetchurl {
    url = "https://dl.stencil.so/builds/tern/${build}/Tern-${version}-linux-x86_64.tar.gz";
    inherit sha256;
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # charges par dlopen : pile gpu/wayland/x11, audio, pam (verrou) et le moteur
  # web des blocs navigateur (webkitgtk 4.1, deja sur games).
  runtimeDependencies = [
    addDriverRunpath.driverLink
  ]
  ++ map lib.getLib [
    alsa-lib
    libglvnd
    libpulseaudio
    libxcb
    libxkbcommon
    linux-pam
    pipewire
    vulkan-loader
    wayland
    webkitgtk_4_1
  ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 tern $out/bin/tern
    install -Dm644 -t $out/share/licenses/tern LICENSE THIRD-PARTY-NOTICES.txt

    runHook postInstall
  '';

  # apres le fixup (autoPatchelfHook) : `tern register` ecrit l'entree .desktop,
  # le gestionnaire tern:// et les icones dans XDG_DATA_HOME. xdg-mime manque au
  # bac a sable, la commande echoue donc a la fin, une fois les fichiers ecrits.
  # l'entree "ouvrir avec" revendique 131 types (archives, json, code, dossiers)
  # sans defaut dans apps.nix : on lui retire MimeType pour ne pas prendre la
  # place d'ark ou de zed. `tern FICHIER` ouvre toujours un fichier.
  postPhases = [ "registerPhase" ];
  registerPhase = ''
    HOME=$TMPDIR XDG_CONFIG_HOME=$TMPDIR/config XDG_DATA_HOME=$out/share \
      $out/bin/tern register >/dev/null 2>&1 || true
    test -f $out/share/applications/so.stencil.tern.desktop
    test -f $out/share/icons/hicolor/512x512/apps/so.stencil.tern.png
    sed -i '/^MimeType=/d' $out/share/applications/so.stencil.tern.open.desktop
    rm -rf $out/share/xfce4 $out/share/applications/mimeinfo.cache $out/share/icons/hicolor/icon-theme.cache
  '';

  meta = {
    description = "Native multiplexing terminal with a persistent session daemon";
    homepage = "https://stencil.so/tern";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "tern";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
