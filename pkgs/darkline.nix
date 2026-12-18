# darkline (anomaly) : lecteur et editeur pdf natif en rust (app bureau et cli).
# paquet .deb officiel du service de releases d'anomaly : il contient le fichier
# .desktop deja traduit et toutes les tailles d'icones, en plus de darkline et
# darkline-desktop. sommei prend darkline-darwin.nix.
# les bibliotheques graphiques, audio et video sont chargees par dlopen, d'ou
# runtimeDependencies (patchees dans le runpath par autoPatchelfHook).
# `just update` avance version et sha256 via `just bump-darkline`.
{
  lib,
  stdenv,
  fetchurl,
  addDriverRunpath,
  alsa-lib,
  autoPatchelfHook,
  dpkg,
  fontconfig,
  gst_all_1,
  libglvnd,
  libpulseaudio,
  libx11,
  libxcb,
  libxcursor,
  libxkbcommon,
  vulkan-loader,
  wayland,
}:

let
  version = "0.0.0-dev-288";
  debSha256 = "46e2f37d852fbed21ed47d5fbf5a1e720daab856f298b3b7a0ea9acd26578ab4";
in
stdenv.mkDerivation {
  pname = "darkline";
  inherit version;

  src = fetchurl {
    url = "https://anoma.ly/release/darkline/files/${debSha256}/darkline-${version}-linux-x64.deb";
    sha256 = debSha256;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
  ];

  buildInputs = [
    stdenv.cc.cc.lib
  ];

  # charges par dlopen : pile gpu/wayland/x11, polices, audio et medias integres.
  # getLib : la sortie par defaut de fontconfig est -bin, sans la bibliotheque.
  runtimeDependencies = [
    addDriverRunpath.driverLink
  ]
  ++ map lib.getLib [
    alsa-lib
    fontconfig
    gst_all_1.gst-plugins-base
    gst_all_1.gstreamer
    libglvnd
    libpulseaudio
    libx11
    libxcb
    libxcursor
    libxkbcommon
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

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/bin usr/share $out/

    runHook postInstall
  '';

  meta = {
    description = "Native PDF reader and editor";
    homepage = "https://anoma.ly/darkline";
    license = with lib.licenses; [
      mit
      asl20
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "darkline-desktop";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
