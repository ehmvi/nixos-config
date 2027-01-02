# host: games
# desktop pc — gaming/multimedia
{
  pkgs,
  lib,
  inputs,
  theme,
  username,
  ...
}:
let
  # le .desktop du paquet ouvre le programme dans un terminal quelconque,
  # sans classe, donc hyprland ne peut pas le placer. celui-ci passe devant
  # et ouvre wezterm avec une classe a lui, envoyee sur le workspace 10.
  monitorLauncher =
    {
      name,
      desktopName,
      class,
      command,
      icon,
    }:
    lib.hiPrio (
      pkgs.makeDesktopItem {
        inherit
          name
          desktopName
          icon
          ;
        exec = "wezterm start --always-new-process --class ${class} -- ${command}";
        terminal = false;
        categories = [
          "System"
          "Monitor"
        ];
        startupWMClass = class;
      }
    );
  # handbrake ajoute son patch A26 a ffmpeg, deja integre a ffmpeg 8.1.4 : il ne
  # s'applique plus et le build echoue. on le retire. a enlever quand
  # NixOS/nixpkgs#607442 arrive dans unstable.
  handbrake = pkgs.handbrake.overrideAttrs (
    old:
    let
      inherit (old.passthru) ffmpeg-hb;
      fixed = ffmpeg-hb.overrideAttrs (ff: {
        patches = lib.filter (p: !lib.hasInfix "/contrib/ffmpeg/A26-" (toString p)) ff.patches;
      });
    in
    {
      buildInputs = map (p: if p == ffmpeg-hb then fixed else p) old.buildInputs;
    }
  );
  # supprime chaque jour les dossiers de build cargo de bubbleton inutilises
  # depuis 5 jours (hors dossiers en cours d'utilisation ou non-cargo).
  bubbletonTargetClean = pkgs.writeShellApplication {
    name = "bubbleton-target-clean";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.gnugrep
    ];
    text = builtins.readFile ./bubbleton-target-clean.sh;
  };
in

{
  imports = [
    ./hardware.nix
    ./storage.nix
    ../../modules/core
    ../../modules/desktop
    ../../modules/hardware/nvidia.nix
    ../../modules/hardware/health.nix
    ../../modules/hardware/nvidia-power.nix
    ../../modules/hardware/coolercontrol.nix
    ../../modules/hardware/bluetooth.nix
    ../../modules/programs/cli.nix
    ../../modules/programs/gaming.nix
    ../../modules/programs/office.nix
    ../../modules/programs/apps.nix
    ../../modules/programs/craft.nix
    ../../modules/programs/mpv.nix
    ../../modules/programs/spicetify.nix
    ../../modules/programs/sunshine.nix
    ../../modules/programs/ollama.nix
    ../../modules/programs/docker.nix
    ../../modules/programs/remotion.nix
    # runner forgejo : compile ce flake a chaque push (docs/ci.md)
    ../../modules/programs/forgejo-runner.nix
    # applique main tout seul, en direct ou au prochain demarrage (docs/ci.md)
    ../../modules/programs/autodeploy.nix
    ./rgb-off.nix
    # hex : dictee vocale locale, paquet du flake amont construit en local (rust).
    # les modeles se telechargent a part : hex model install. mise a jour :
    # nix flake update hex.
    inputs.hex.nixosModules.hex
  ];

  programs.hex.enable = true;

  networking.hostName = "games";
  # shields-up reste enregistre par tailscaled. retirer le drapeau ne
  # le coupe pas : tailscaled-set ne lancerait plus `tailscale set`.
  # false le coupe a chaque demarrage.
  services.tailscale.extraSetFlags = [ "--shields-up=false" ];
  # reveil a distance depuis le pi (wake-on-lan)
  networking.interfaces.eno1.wakeOnLan.enable = true;
  # ssh depuis sommei, pour reprendre la main quand games est verrouille
  # (moonlight ne montre alors qu'un ecran noir). cle seule, pas de root.
  # openFirewall reste faux : le port 22 ne s'ouvre que sur tailscale0.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      # seul le compte principal peut se connecter, meme si un autre compte
      # recevait un jour une cle. X11Forwarding est deja faux par defaut.
      AllowUsers = [ username ];
    };
  };
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];
  # cle ed25519 de sommei
  users.users.${username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAyp/bRQFAe8wt11OeS9FOjwQjpaxp8f9Y+2NOxAeXSh"
  ];
  # sauvegarde restic vers pi5 en lan : le tailnet bloque tag:games -> tag:server sur tcp:22
  fyrr.backup = {
    remoteHost = "192.168.1.10";
    sshKeyRel = ".ssh/restic_games";
  };
  # git-lfs pour le depot de fichiers .blend, seulement sur games
  programs.git.lfs.enable = true;
  fyrr.wayle.configFile = ../../config/wayle/config-games.toml;
  # fond du bureau : sainte catherine (onorio marinari), recadre en 2560x1440
  fyrr.wallpapers.desktop = ./wallpaper.jpg;
  # hyprlock et sddm : la galerie de leopold-guillaume (david teniers), recadree en 2560x1440.
  # fond charge : panneau sombre derriere l'heure
  fyrr.wallpapers.lock = ./lockscreen.jpg;
  fyrr.hyprlock.panel = true;

  boot.kernelModules = [ "nct6775" ];
  # terminus 12x24 : lisible en 1440p sans trop perdre de colonnes
  console.font = "ter-v24n";

  # fwupd : firmware via lvfs (ssd, peripheriques usb, parfois la carte mere).
  # un timer rafraichit la liste lvfs. rien ne s'installe sans `fwupdmgr update`.
  services.fwupd.enable = true;

  # compresse ce qui s'ecrit a partir de maintenant, sans lourdeur sur ce cpu (niveau 1).
  # btrfs saute seul ce qui se compresse mal (videos, modeles). une partie des jeux reste
  # compressee : lire 100 mo/s coute alors environ 7 % d'un coeur. une option de montage
  # vaut pour tout le volume, donc / et /home. noatime : pas d'ecriture a chaque lecture.
  # commit=60 : divise par deux les commits periodiques de metadonnees (defaut 30 s) sur le ssd qlc.
  fileSystems."/".options = [
    "compress=zstd:1"
    "noatime"
    "commit=60"
  ];
  fileSystems."/home".options = [
    "compress=zstd:1"
    "noatime"
    "commit=60"
  ];
  # scrub mensuel : relit chaque bloc et verifie sa somme de controle, seul moyen
  # de voir une corruption silencieuse. / et /home sont le meme volume, un seul
  # scrub couvre les deux. le trim hebdomadaire est deja actif (fstrim par defaut).
  # le module le lance en cpu idle. sa priorite d'e/s ne compte pas en ordonnanceur
  # none : un scrub pendant un jeu peut ralentir ses chargements, quelques minutes.
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };

  # artcraft launcher installe les apps en appimage dans ~/Applications et les
  # lance directement. binfmt les fait passer par appimage-run : sans lui, nixos
  # refuse de les demarrer (pas de /lib64/ld-linux).
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # nixpkgs marque ventoy "insecure" a cause de ses blobs binaires, quelle que
  # soit la version (nixpkgs#404663). le filtre porte sur le nom : une liste
  # permittedInsecurePackages casserait l'eval a chaque release. ce predicat
  # remplace cette liste : elle serait ignoree ici.
  nixpkgs.config.allowInsecurePredicate = pkg: lib.getName pkg == "ventoy";

  system.stateVersion = "25.11";
  environment.systemPackages = [
    # blender sans cuda : cudaSupport = true compile depuis les sources, sans cache binaire
    pkgs.blender
    # release linux officielle : le paquet nixpkgs exige la rom us a la compilation
    (pkgs.callPackage ../../pkgs/sm64coopdx.nix { })
    # decoupe video sans reencodage. nixpkgs suit la derniere release upstream.
    # le paquet source est dans le cache. losslesscut-bin reconstruirait un wrapper fhs en local.
    pkgs.losslesscut
    # transcodage et compression video (gui gtk4 + HandBrakeCLI), avec svt-av1/x265/x264
    # et nvenc (av1/hevc/h264 sur la rtx 4070). handbrake charge libnvidia-encode.so.1 par
    # dlopen : sans /run/opengl-driver/lib dans LD_LIBRARY_PATH, nvenc disparait. le paquet
    # se compile en local tant que l'override ci-dessus reste.
    (pkgs.symlinkJoin {
      name = "handbrake-nvenc";
      paths = [ handbrake ];
      nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
      postBuild = ''
        for program in ghb HandBrakeCLI; do
          rm "$out/bin/$program"
          makeWrapper "${handbrake}/bin/$program" "$out/bin/$program" \
            --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib
        done
      '';
    })
    # prise de notes. unfree, autorise globalement (modules/shared/nix.nix).
    pkgs.obsidian
    # messagerie simplex. l'appimage est dans le cache ; le wrapper fhs s'assemble en local
    pkgs.simplex-chat-desktop
    # msga : client slack natif (c++), pas electron. paquet du flake amont,
    # construit en local (pas de cache). mise a jour : nix flake update msga.
    inputs.msga.packages.${pkgs.stdenv.hostPlatform.system}.default
    # cles usb multiboot. ventoy en terminal, ventoy-web pour l'interface web
    # sur localhost. les deux demandent root. unfree et insecure, voir plus haut.
    pkgs.ventoy
    # t3 code nightly, a cote de la stable (modules/programs/apps.nix). donnees
    # separees dans ~/.t3-nightly, voir le paquet.
    (pkgs.callPackage ../../pkgs/t3code-nightly.nix { })
    # lanceur de la suite craft (photocraft, filmcraft...). release linux officielle.
    (pkgs.callPackage ../../pkgs/artcraft-launcher.nix { })
    # bloodshot : studio de film en code (anomaly), cli et visionneuse, comme sur sommei
    (pkgs.callPackage ../../pkgs/bloodshot.nix { })
    # figma n'a pas de client linux officiel : figma-linux est l'enveloppe electron
    # non officielle.
    pkgs.figma-linux
    # paper (paper.design), outil de design. .deb officiel, voir pkgs/paper-desktop.nix
    (pkgs.callPackage ../../pkgs/paper-desktop.nix { })
    # grok build (x.ai/build) : l'app bureau est cursor, la cli est grok.
    # voir pkgs/cursor.nix et pkgs/grok-build.nix
    (pkgs.callPackage ../../pkgs/cursor.nix { })
    (pkgs.callPackage ../../pkgs/grok-build.nix { })
    # omp (oh my pi) : agent de code en terminal. le paquet nixpkgs est dans le cache,
    # le flake amont compilerait en local. etat dans ~/.omp.
    pkgs.omp
    # opencode : agent de code (cli et app bureau). paquets nixpkgs dans le cache ;
    # sommei prend la formule opencode-v2 et le cask.
    pkgs.opencode
    pkgs.opencode-desktop
    # codex (openai) : agent de code en terminal, detecte par t3 code dans le path.
    # pris dans llm-agents (cache numtide), comme sur sommei : le canal
    # unstable a plusieurs versions de retard. etat dans ~/.codex.
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    # outils que les agents de code appellent sans cesse : absents du path, chaque
    # session perdait des appels a les chercher. sommei a deja jq.
    pkgs.jq
    # un simple lien vers python3 : le paquet entier installerait aussi sa sortie
    # doc, qui ne se construit pas dans ce nixpkgs
    (pkgs.runCommand "python3-bin" { } ''
      mkdir -p $out/bin
      ln -s ${pkgs.python3}/bin/python3 $out/bin/python3
    '')
    # daw. nixpkgs suit la derniere release upstream. unfree, donc hors du
    # cache : le .deb se telecharge et le paquet se construit en local.
    pkgs.bitwig-studio
    # mixeur audio live et hote VST2/VST3 (pipewire/jack), paquet du flake amont
    # construit en local (rust). mise a jour via `just bump-bubbleton`.
    inputs.bubbleton.packages.${pkgs.stdenv.hostPlatform.system}.default
    # plugins vst3 pour le traitement micro dans bubbleton (eq, compresseur, rnnoise).
    # lies dans /run/current-system/sw/lib/vst3, scanne par defaut par bubbleton.
    pkgs.lsp-plugins
    pkgs.rnnoise-plugin.vst3
    # client torrent (qt). son .desktop prend les liens magnet et les .torrent.
    pkgs.qbittorrent
    # suivi du systeme. btm : processus, disques, reseau, temperatures.
    # nvtop : la rtx 4070 (nvtopPackages.nvidia est devenu nvtop, toutes cartes).
    # la config de btm est liee juste en dessous.
    # les lanceurs remplacent le .desktop d'origine (meme nom de fichier).
    pkgs.bottom
    pkgs.nvtop
    (monitorLauncher {
      name = "bottom";
      desktopName = "Bottom";
      class = "ws10-btm";
      command = "btm";
      icon = "bottom-system-monitor";
    })
    (monitorLauncher {
      name = "nvtop";
      desktopName = "Nvtop";
      class = "ws10-nvtop";
      command = "nvtop";
      icon = "nvtop";
    })
  ];

  # micro virtuel pipewire pour la sortie traitee de bubbleton (samson q2u sur ur22c).
  # apparait comme "Bubbleton Mic" dans les apps et en sortie jack dans bubbleton.
  services.pipewire.extraConfig.pipewire."99-bubbleton-mic" = {
    "context.objects" = [
      {
        factory = "adapter";
        args = {
          "factory.name" = "support.null-audio-sink";
          "node.name" = "bubbleton-mic";
          "node.description" = "Bubbleton Mic";
          "media.class" = "Audio/Source/Virtual";
          "audio.position" = "FL,FR";
          "monitor.passthrough" = true;
        };
      }
    ];
  };

  # "Bubbleton Mic" devient le micro par defaut de toutes les apps quand bubbleton
  # l'alimente ; sinon elles reprennent le micro par defaut habituel (ur22c brut).
  services.pipewire.wireplumber = {
    extraScripts."bubbleton-mic.lua" = builtins.readFile ../../config/wireplumber/bubbleton-mic.lua;
    configPackages = [
      (pkgs.writeTextDir "share/wireplumber/wireplumber.conf.d/99-bubbleton-mic.conf" (
        builtins.readFile ../../config/wireplumber/bubbleton-mic.conf
      ))
    ];
  };

  # signal suit toujours le micro par defaut ci-dessus. son propre reglage ne tient pas :
  # il choisit un micro precis tout seul quand la liste des peripheriques change.
  # "ringrtc" : les appels. "Signal" : le reste de l'app, dont les messages vocaux.
  services.pipewire.extraConfig.pipewire-pulse."99-signal-mic" = {
    "stream.rules" = [
      {
        matches = [
          {
            "application.name" = "ringrtc";
            "media.class" = "Stream/Input/Audio";
          }
          {
            "application.name" = "~Signal.*";
            "media.class" = "Stream/Input/Audio";
          }
        ];
        actions.update-props."target.object" = null;
      }
    ];
  };

  # nettoyage quotidien des dossiers de build cargo de bubbleton inutilises depuis 5 jours.
  # en priorite cpu idle, comme nix-gc, pour ne pas gener un jeu ou un stream.
  systemd.user.services.bubbleton-target-clean = {
    description = "supprime les dossiers de build bubbleton inutilises depuis 5 jours";
    environment.MAX_AGE_DAYS = "5";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe bubbletonTargetClean;
      CPUSchedulingPolicy = "idle";
    };
  };
  systemd.user.timers.bubbleton-target-clean = {
    description = "nettoyage quotidien des dossiers de build bubbleton";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  # btm lit ~/.config/bottom/bottom.toml. ses couleurs viennent de theme.nix (theme.render).
  # cargo lit ~/.cargo/config.toml pour desactiver l'incremental et les infos de debug.
  # hex : son entree autostart ecrite par l'app appelle .hex-wrapped en direct
  # (std::env::current_exe) et saute le wrapper nix qui ajoute wtype et LD_LIBRARY_PATH.
  # un lien symbolique gere par hjem passe par le wrapper et empeche hex de la reecrire.
  hjem.users.${username}.files = {
    ".config/bottom/bottom.toml".text = theme.render ../../config/bottom/bottom.toml;
    ".cargo/config.toml".source = ../../config/cargo/config.toml;
    ".config/autostart/anomaly.hex.desktop" = {
      source = ../../config/hex/anomaly.hex.desktop;
      clobber = true;
    };
  };
}
