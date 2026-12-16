# apple-fonts : sf pro, sf compact, sf mono, new york (polices systeme d'apple).
# hors nixpkgs (licence apple, non libre). sf pro porte le logo apple (U+F8FF)
# et les glyphes sf symbols (zone privee U+100000+) : les pages et les textes
# ecrits sur mac les affichent au lieu de carres vides.
# chaque .dmg contient un .pkg, dont le Payload est une archive cpio : 7zz
# ouvre les trois couches. les urls ne sont pas versionnees : si apple publie
# une nouvelle version, le hash change, `nix-prefetch-url <url>` donne le nouveau.
{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

let
  dmg =
    name: sha256:
    fetchurl {
      url = "https://devimages-cdn.apple.com/design/resources/download/${name}.dmg";
      inherit sha256;
    };
in
stdenvNoCC.mkDerivation {
  pname = "apple-fonts";
  version = "2026-12";

  srcs = [
    (dmg "SF-Pro" "1ih58s3l4q4iilgql2bak9pajs2jipg17ac47hxqqa3w4n46b4av")
    (dmg "SF-Compact" "1lms24i7m4k116i5hqa2b0yqwn97df9y9asn8v580i398bq08q27")
    (dmg "SF-Mono" "0ibrk9fvbq52f5qnv1a8xlsazd3x3jnwwhpn2gwhdkdawdw0njkd")
    (dmg "NY" "1x7qi3dqwq1p4l3md31cd93mcds3ba7rgsmpz0kg7h3caasfsbhw")
  ];

  nativeBuildInputs = [ _7zz ];

  unpackPhase = ''
    runHook preUnpack
    for src in $srcs; do
      work=$(mktemp -d)
      7zz x -y -o"$work/dmg" "$src" >/dev/null
      # le .pkg du dmg est une archive xar ; dedans, un second .pkg porte le Payload
      find "$work/dmg" -type f -name '*.pkg' -exec 7zz x -y -o"$work/xar" {} \; >/dev/null
      find "$work/xar" -type f -path '*.pkg/Payload' -print0 | while IFS= read -r -d "" payload; do
        7zz x -y -o"$work/cpio" "$payload" >/dev/null
        7zz x -y -o"$work/files" "$work"/cpio/* >/dev/null
        rm -rf "$work/cpio"
      done
      mkdir -p fonts
      find "$work/files" \( -name '*.otf' -o -name '*.ttf' \) -exec cp {} fonts/ \;
      rm -rf "$work"
    done
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -Dm444 -t $out/share/fonts/opentype fonts/*.otf
    install -Dm444 -t $out/share/fonts/truetype fonts/*.ttf
    runHook postInstall
  '';

  meta = {
    description = "Apple system fonts (SF Pro, SF Compact, SF Mono, New York) with the Apple logo and SF Symbols glyphs";
    homepage = "https://developer.apple.com/fonts/";
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
  };
}
