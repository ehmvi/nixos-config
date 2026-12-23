# module: programs/mpv
# mpv et memento, sur games et sommei (nixos et darwin) : memes reglages, raccourcis,
# scripts et shaders (config/mpv). ne change d'une machine a l'autre que ce qui depend
# du gpu ou du systeme : decodage materiel, mpris, et le rendu de memento.
{
  pkgs,
  lib,
  theme,
  username,
  ...
}:

let
  darwin = pkgs.stdenv.hostPlatform.isDarwin;
  shaders = "${pkgs.mpv-shim-default-shaders}/share/mpv-shim-default-shaders/shaders";
  mpvConf = builtins.readFile ../../config/mpv/mpv.conf;
  inputConf = builtins.readFile ../../config/mpv/input.conf;

  # memento : lecteur video base sur mpv pour le japonais. sommei prend le .zip officiel
  # (memento-darwin.nix), nixpkgs est linux seulement.
  # games : meme kdeglobals que le reste du bureau, avec le bleu du theme a la place de l'accent,
  # pour ne pas le confondre avec mpv (uosc garde l'accent). le dossier passe devant
  # /etc/xdg ; ~/.config/kdeglobals ne porte pas de couleurs.
  memento =
    if darwin then
      pkgs.callPackage ../../pkgs/memento-darwin.nix { }
    else
      pkgs.symlinkJoin {
        name = "memento-${pkgs.memento.version}";
        paths = [ pkgs.memento ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/memento --prefix XDG_CONFIG_DIRS : ${
            pkgs.writeTextDir "kdeglobals" (
              theme.render (
                builtins.toFile "kdeglobals-memento" (
                  builtins.replaceStrings [ "@accent" ] [ "@blue" ] (builtins.readFile ../../config/kde/kdeglobals)
                )
              )
            )
          }
        '';
      };

  # sommei : shaders d'upscaling coupes au demarrage (batterie), ctrl+1 / ctrl+2 les remettent
  shadersOff = lib.optionalString darwin ''
    glsl-shaders=""
  '';

  # sommei : thumbfast lance un second mpv, cache, pour les apercus. il lui passe MPVBUNDLE,
  # la variable de mpv.app qui demande une icone dans le dock : deux icones par video.
  # on la retire, et on passe par un lien hors de mpv.app pour que macos n'y voie pas une app.
  thumbfastMpv =
    let
      link = pkgs.runCommandLocal "mpv-hors-bundle" { } ''
        mkdir -p $out/bin
        ln -s ${pkgs.mpv.unwrapped}/Applications/mpv.app/Contents/MacOS/mpv $out/bin/mpv
      '';
    in
    pkgs.writeShellScript "thumbfast-mpv" ''
      unset MPVBUNDLE
      exec ${link}/bin/mpv "$@"
    '';

  mementoDir = if darwin then "Library/Preferences/memento" else ".config/memento";
  # absents de memento : uosc (il a ses propres menus) et, sur mac, artcnn : l'opengl de
  # macos s'arrete a 4.1, sans compute shaders. il reste fsrcnnx (ctrl+2)
  mementoSkip = [ "uosc" ] ++ lib.optional darwin "ArtCNN";
in
{
  environment.systemPackages = [
    # mpv avec scripts (uosc, thumbfast, mpris) + yt-dlp pour les flux web
    (pkgs.mpv.override {
      scripts =
        with pkgs.mpvScripts;
        [
          uosc
          thumbfast
        ]
        # touches media via dbus. sur mac, mpv les gere lui-meme
        ++ lib.optional (!darwin) mpris;
    })
    pkgs.yt-dlp
    memento
  ];

  hjem.users.${username}.files = {
    # mpv : config, raccourcis, script-opts (uosc sur theme.nix) et shaders d'upscaling
    ".config/mpv/mpv.conf".text =
      mpvConf
      + ''

        # --- decodage materiel zero-copy, repli cpu si besoin ---
        hwdec=${if darwin then "videotoolbox" else "vulkan,nvdec"}
      ''
      + shadersOff;
    ".config/mpv/input.conf".text = inputConf;
    ".config/mpv/script-opts/uosc.conf".text = theme.render ../../config/mpv/script-opts/uosc.conf;
    ".config/mpv/script-opts/thumbfast.conf".text =
      builtins.readFile ../../config/mpv/script-opts/thumbfast.conf
      + lib.optionalString darwin ''
        mpv_path=${thumbfastMpv}
      '';
    ".config/mpv/shaders".source = shaders;

    # memento : son mpv a lui (libmpv) lit son propre dossier, pas ~/.config/mpv.
    # meme mpv.conf, puis ce que memento impose : il dessine la video dans sa
    # fenetre qt en opengl (vo=libmpv, pas gpu-next/vulkan) et le decodage vulkan
    # n'a pas d'interop opengl, nvdec et videotoolbox si. enfin le japonais (config/memento/mpv.conf).
    # mis bout a bout et pas include= : mpv lit l'include apres tout le reste du fichier
    "${mementoDir}/mpv.conf".text =
      mpvConf
      + ''

        # --- memento ---
        vo=libmpv
        gpu-api=auto
        hwdec=${if darwin then "videotoolbox" else "nvdec"}
      ''
      + shadersOff
      + "\n"
      + builtins.readFile ../../config/memento/mpv.conf;
    "${mementoDir}/input.conf".text = lib.concatLines (
      lib.filter (l: !lib.any (s: lib.hasInfix s l) mementoSkip) (lib.splitString "\n" inputConf)
    );
    "${mementoDir}/shaders".source = shaders;
  };
}
