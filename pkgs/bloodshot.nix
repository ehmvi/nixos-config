# bloodshot (anomaly) : studio de film en code, ecrit en blood. cli et visionneuse
# seulement, binaires officiels du service de releases d'anomaly, linux x86_64 (games)
# et macos arm64 (sommei). compiler un film demande le depot source et son `setup`.
# `bloodshot update` refuse un chemin /nix/store : `just bump-bloodshot`
# (dans `just update`) avance version et sha256.
{
  lib,
  stdenv,
  fetchurl,
  addDriverRunpath,
  autoPatchelfHook,
  cairo,
  ffmpeg_8,
  fontconfig,
  freetype,
  fribidi,
  harfbuzz,
  libGLU,
  libexif,
  libglvnd,
  libpng,
  libxcb,
  libxkbcommon,
  makeBinaryWrapper,
  shaderc,
  vulkan-loader,
  wayland,
  zlib,
}:

let
  version = "0.1.1";
  linuxSha256 = "81e318b5fcd81b150e132d4a982801979933cabb27cb2b17d537fe5045decb1f";
  darwinSha256 = "e75da3d380bf8b440f13800d7ad7148d3d218822aa512d0309d42650c94c9486";

  inherit (stdenv.hostPlatform) isLinux isDarwin;
  sha256 = if isDarwin then darwinSha256 else linuxSha256;
  target = if isDarwin then "macos-arm64" else "linux-x64";
in
stdenv.mkDerivation {
  pname = "bloodshot";
  inherit version;

  src = fetchurl {
    url = "https://anoma.ly/release/bloodshot/files/${sha256}/bloodshot-${version}-${target}.tar.gz";
    inherit sha256;
  };

  sourceRoot = ".";

  nativeBuildInputs = lib.optionals isLinux [
    autoPatchelfHook
    makeBinaryWrapper
  ];

  # ffmpeg 8 et pas le ffmpeg par defaut : le binaire demande libavcodec.so.62
  buildInputs = lib.optionals isLinux [
    cairo
    ffmpeg_8
    fontconfig
    freetype
    fribidi
    harfbuzz
    libGLU
    libexif
    libpng
    libxcb
    libxkbcommon
    stdenv.cc.cc.lib
    wayland
    zlib
  ];

  # charges par dlopen (wgpu)
  runtimeDependencies = lib.optionals isLinux (
    [ addDriverRunpath.driverLink ]
    ++ map lib.getLib [
      libglvnd
      vulkan-loader
      wayland
    ]
  );

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  # macos : le binaire est signe et notarise, ne rien reecrire dedans
  dontFixup = isDarwin;

  installPhase = ''
    runHook preInstall

    install -Dm755 bloodshot $out/bin/bloodshot
  ''
  # l'archive macos ne contient que le binaire
  + lib.optionalString isLinux ''
    install -Dm644 -t $out/share/licenses/bloodshot LICENSE THIRD-PARTY-NOTICES.md
  ''
  + ''

    runHook postInstall
  '';

  # ffmpeg, ffprobe et glslc sont lances par leur nom. sommei a deja ffmpeg dans le path
  postFixup = lib.optionalString isLinux ''
    wrapProgram $out/bin/bloodshot --prefix PATH : ${
      lib.makeBinPath [
        ffmpeg_8
        shaderc
      ]
    }
  '';

  meta = {
    description = "Code-first film studio written in Blood";
    homepage = "https://github.com/anomalyco/bloodshot";
    license = lib.licenses.mit;
    platforms = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
    mainProgram = "bloodshot";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
