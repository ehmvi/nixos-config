# paper (paper.design) : outil de design, client electron construit par todesktop.
# .deb officiel, hors nixpkgs. download.paper.design/linux/deb suit toujours la
# derniere version : on prend l'url versionnee du cdn todesktop, que liste
# latest-linux.yml (meme fichier, meme sha256 que l'index apt).
# deux binaires go statiques viennent avec (la cli paper, tsc) : autoPatchelf
# les saute, la cli est exposee en $out/bin/paper.
# la mise a jour integree ne tourne qu'en appimage (todesktop la saute ici) :
# `just update` passe version, build et hash a la derniere release.
{
  lib,
  stdenv,
  fetchurl,
  alsa-lib,
  at-spi2-atk,
  autoPatchelfHook,
  cairo,
  copyDesktopItems,
  cups,
  dbus,
  dpkg,
  expat,
  glib,
  gtk3,
  libdrm,
  libGL,
  libgbm,
  libnotify,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  libxscrnsaver,
  libxtst,
  makeDesktopItem,
  makeShellWrapper,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  vulkan-loader,
  wayland,
  wrapGAppsHook3,
  xdg-utils,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "paper-desktop";
  version = "0.5.19";
  # identifiant de build todesktop, dans le nom du fichier amont
  build = "261113wtgdq1unn";

  src = fetchurl {
    url = "https://download.todesktop.com/2601167vjw8xe/paper-desktop-${finalAttrs.version}-build-${finalAttrs.build}-amd64.deb";
    hash = "sha256-HJtG+WAh8zm2tV4GjWjXJvIT7aw9Lb3IP8gU34u7MH8=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    dpkg
    makeShellWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libgbm
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libxscrnsaver
    libxtst
    nspr
    nss
    pango
    stdenv.cc.cc.lib
  ];

  # charges par dlopen
  runtimeDependencies = [
    libGL
    libnotify
    pipewire
    systemd
    vulkan-loader
    wayland
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec $out/bin $out/share
    cp -r opt/Paper $out/libexec/paper
    cp -r usr/share/icons $out/share/

    runHook postInstall
  '';

  # ELECTRON_RUN_AS_NODE : herite d'un terminal ouvert par une autre app electron,
  # electron tournerait en simple node, sans fenetre ni message.
  # xdg-utils : xdg-open pour la connexion par le navigateur (retour en paper://).
  preFixup = ''
    makeShellWrapper $out/libexec/paper/paper-desktop $out/bin/paper-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --unset ELECTRON_RUN_AS_NODE \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
    ln -s $out/libexec/paper/resources/app.asar.unpacked/dist/cli-bin/linux-x64/paper $out/bin/paper
  '';

  # le .desktop amont passe par /bin/sh et /opt/Paper : on le refait
  desktopItems = [
    (makeDesktopItem {
      name = "paper-desktop";
      desktopName = "Paper";
      comment = "Design tool";
      exec = "paper-desktop %U";
      icon = "paper-desktop";
      startupWMClass = "Paper";
      mimeTypes = [
        "x-scheme-handler/paper"
        "x-scheme-handler/paper-dev"
      ];
      categories = [ "Graphics" ];
    })
  ];

  meta = {
    description = "Design tool to create, share and ship your work";
    homepage = "https://paper.design";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "paper-desktop";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
