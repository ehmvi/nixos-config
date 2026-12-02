# cursor : l'app bureau de grok build (x.ai/build). la page de telechargement
# grok build renvoie vers l'appimage cursor de downloads.cursor.com.
# nixpkgs code-cursor est en retard sur le feed stable : on garde sa recette
# (buildVscode, wrapper, .desktop) et on remplace seulement l'appimage.
# la mise a jour integree ne s'applique pas dans le store : `just update`
# passe version, commit et hash a la derniere release (just bump-cursor).
# quand nixpkgs a rattrape, revenir a pkgs.code-cursor et supprimer ce fichier.
{
  lib,
  appimageTools,
  code-cursor,
  fetchurl,
}:

let
  pname = "cursor";
  version = "3.32.24";
  commit = "35373c21b6adbc9abeeaff77fdc78e2c008ba8a2";
  oldRg = "@vscode/ripgrep/bin/rg";
in
code-cursor.overrideAttrs (old: {
  inherit version;
  src = appimageTools.extract {
    inherit pname version;
    src = fetchurl {
      url = "https://downloads.cursor.com/production/${commit}/linux/x64/Cursor-${version}-x86_64.AppImage";
      hash = "sha256-vAKYw1ZSxv3STJs9UJy5mIBew+1pvvcx3pqZM82Jnz8=";
    };
  };
  sourceRoot = "${pname}-${version}-extracted/usr/share/cursor";
  # depuis 3.32, rg vit dans @cursor/ripgrep-linux-x64 (@vscode/ripgrep n'en
  # garde que le chargeur). la recette nixpkgs remplace encore l'ancien chemin
  # par le rg de nixpkgs : on la redirige. l'assert casse l'eval si nixpkgs
  # change de chemin, plutot que de garder le rg amont sans rien dire.
  postPatch =
    assert lib.assertMsg (lib.hasInfix oldRg old.postPatch)
      "pkgs/cursor.nix : la recette nixpkgs ne remplace plus ${oldRg}, revoir le correctif ripgrep";
    lib.replaceString oldRg "@cursor/ripgrep-linux-x64/bin/rg" old.postPatch;
})
