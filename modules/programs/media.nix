# Lecteurs video partages par les bureaux NixOS.
{ pkgs, theme, ... }:
{
  environment.systemPackages = with pkgs; [
    # mpv avec scripts (uosc, thumbfast, mpris) + yt-dlp pour les flux web
    (mpv.override {
      scripts = with mpvScripts; [
        uosc
        thumbfast
        mpris
      ];
    })
    yt-dlp
    # memento : lecteur video base sur mpv pour le japonais. sommei prend memento-darwin.nix.
    # meme kdeglobals que le reste du bureau, avec le bleu du theme a la place de l'accent,
    # pour ne pas le confondre avec mpv (uosc garde l'accent). le dossier passe devant
    # /etc/xdg ; ~/.config/kdeglobals ne porte pas de couleurs.
    (symlinkJoin {
      name = "memento-${memento.version}";
      paths = [ memento ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/memento --prefix XDG_CONFIG_DIRS : ${
          writeTextDir "kdeglobals" (
            theme.render (
              builtins.toFile "kdeglobals-memento" (
                builtins.replaceStrings [ "@accent" ] [ "@blue" ] (builtins.readFile ../../config/kde/kdeglobals)
              )
            )
          )
        }
      '';
    })
  ];
}
