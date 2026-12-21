# module: programs/apps
# general graphical apps (browser, file manager, media, terminals, editors, chat)
{
  pkgs,
  lib,
  inputs,
  theme,
  ...
}:

{
  environment.systemPackages = with pkgs; [
    bitwarden-desktop
    brave
    # ladybird : .deb officiel ubuntu 24.04 (alpha), hors nixpkgs. sommei prend ladybird-darwin.nix
    (callPackage ../../pkgs/ladybird.nix { })
    kdePackages.ark
    kdePackages.dolphin # file manager
    kdePackages.kio # kio plumbing (required)
    kdePackages.kio-extras # extra protocols (sftp, etc.)
    kdePackages.kio-fuse # mount remote filesystems
    # miniatures de dolphin : workers kio lances a la navigation, rien ne reste en memoire
    kdePackages.ffmpegthumbs # videos
    kdePackages.kdegraphics-thumbnailers # pdf, ps, raw
    kdePackages.kimageformats # webp, avif, heif, jxl
    imv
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
    # darkline : lecteur et editeur pdf natif (app bureau et cli). sommei prend darkline-darwin.nix
    (callPackage ../../pkgs/darkline.nix { })
    # tern : terminal multiplexeur natif (stencil labs), archive officielle. sommei prend tern-darwin.nix
    (callPackage ../../pkgs/tern.nix { })
    super-productivity # taches et suivi du temps. sommei prend le cask
    obs-studio
    ente-auth
    gajim
    mumble # chat vocal
    signal-desktop
    equibop # client Discord principal, session/config séparées de Vesktop (voulu)
    vesktop # 2e client Discord, session/config séparées d'Equibop (voulu)
    wezterm
    zed-editor
    # t3 code : interface pour les agents. claude code a la place de codex.
    # gh et git restent. games seulement (ce module n'est pas
    # importe par sommei, qui prend le cask).
    # la voix charge koffi et ggml par dlopen. le runpath d'electron ne
    # resout pas leurs dependances, d'ou "Voice input failed" sans
    # libstdc++ ni libvulkan.
    (
      let
        # 0.1.14 : retour des quotas Antigravity via `agy usage` (pingdotgg/t3code#47750)
        # et settle hors-ligne (pingdotgg/t3code#24917, des 0.1.12).
        # nixpkgs est reste a 0.1.8 : enlever version, src, pnpmDeps et
        # t3code-resource-monitor quand NixOS/nixpkgs#589125 arrive dans unstable.
        version = "0.1.14";
        src = fetchFromGitHub {
          owner = "pingdotgg";
          repo = "t3code";
          tag = "v${version}";
          hash = "sha256-sR8dtnMN4GgSDIxpHf184n5LmclPPLGXsw+twSI/IlE=";
        };
        t3 = t3code.override {
          enableClaude = true;
          enableCodex = false;
          t3code-unwrapped = t3code.unwrapped.overrideAttrs (old: {
            inherit version src;
            pnpmDeps = fetchPnpmDeps {
              pnpm = pnpm_12;
              inherit (old) pname pnpmWorkspaces;
              inherit version src;
              fetcherVersion = 5;
              hash = "sha256-OOWOuXgI5fEcdAF+SjJnJW5waKB9vMxHHYk1JtesL1o=";
            };
            # vite.config.ts utilise deja "127.0.0.1" en amont des 0.1.14
            postPatch = lib.replaceStrings [ "--replace-fail" ] [ "--replace-warn" ] (old.postPatch or "");
          });
          t3code-resource-monitor = t3code.resourceMonitor.overrideAttrs (old: {
            inherit version src;
            cargoDeps = rustPlatform.fetchCargoVendor {
              inherit (old) pname sourceRoot;
              inherit version src;
              hash = "sha256-QartZALjE2BxgfKcV3CJjtG6oSNE/Vcbz2ESx1UrRbk=";
            };
            # un test appelle date avec la syntaxe bsd
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/main.rs \
                --replace-fail '"-r",' '"-d",' \
                --replace-fail '&(row.start_time_micros / 1_000_000).to_string(),' \
                               '&format!("@{}", row.start_time_micros / 1_000_000),'
            '';
          });
        };
      in
      symlinkJoin {
        name = "t3code-speech-libs";
        paths = [ t3 ];
        nativeBuildInputs = [ makeBinaryWrapper ];
        postBuild = ''
          for program in "$out/bin"/*; do
            wrapProgram "$program" \
              --prefix LD_LIBRARY_PATH : ${
                lib.escapeShellArg (
                  lib.makeLibraryPath [
                    stdenv.cc.cc.lib
                    vulkan-loader
                  ]
                )
              }
          done
        '';
      }
    )
    # mistral vibe : agent de code, fournit vibe et vibe-acp (que t3 code lance
    # via le registre acp). connexion par navigateur = forfait mistral, pas de cle api.
    (callPackage ../../pkgs/mistral-vibe.nix { })
    # vibe est une tui : ce lanceur l'ouvre dans wezterm, classe vibe, que
    # hyprland envoie sur le workspace 2 (config/hypr/hyprland.lua).
    # sans --always-new-process, wezterm reutilise son processus et ignore --class.
    (makeDesktopItem {
      name = "mistral-vibe";
      desktopName = "Mistral Vibe";
      comment = "Mistral coding agent";
      exec = "wezterm start --always-new-process --class vibe -- vibe";
      icon = "utilities-terminal";
      startupWMClass = "vibe";
      categories = [ "Development" ];
    })
    # deepseek harness : agent de code (dsh). `dsh web` ouvre l'interface, etat dans
    # ~/.dsh. le paquet nixpkgs est linux seulement : sommei prend le cask.
    deepseek-harness
    # le paquet n'a pas de .desktop : ce lanceur demarre le serveur dans wezterm et
    # ouvre le navigateur. fermer ce terminal arrete le serveur. port fixe (3080) :
    # un second lancement echoue et affiche l'erreur, la page deja ouverte reste valable.
    (makeDesktopItem {
      name = "deepseek-harness";
      desktopName = "DeepSeek Harness";
      comment = "DeepSeek coding agent";
      exec = "wezterm start --always-new-process --class deepseek-harness -- dsh web";
      icon = "${deepseek-harness}/libexec/dsh/apps/desktop/resources/icon.png";
      startupWMClass = "deepseek-harness";
      categories = [ "Development" ];
    })
    kdePackages.kate
    kdePackages.qttools
    kdePackages.kdenlive
    # grok-bot : hors nixpkgs, appimage epingle dans pkgs/grok-bot.nix
    (callPackage ../../pkgs/grok-bot.nix { })
    # hermes desktop (nous research) : electron, avec le runtime hermes-agent.
    # pris dans llm-agents (cache numtide). l'etat reste dans ~/.hermes.
    # sommei prend le cask.
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.hermes-desktop
  ];

  # bitwarden reecrit ~/.config/autostart tant que son option "start at login" est
  # cochee : on masque l'unite que systemd en tire. le lancer a la main marche toujours.
  systemd.user.units."app-bitwarden@autostart.service".enable = false;

  # file type (mime) → default application associations
  # pas de joker dans mimeapps : chaque type est liste.
  # ~/.config/mimeapps.list passe avant /etc/xdg/mimeapps.list
  xdg.mime.defaultApplications =
    # images : imv
    {
      "image/png" = "imv.desktop";
      "image/jpeg" = "imv.desktop";
      "image/gif" = "imv.desktop";
      "image/webp" = "imv.desktop";
      "image/avif" = "imv.desktop";
      "image/heif" = "imv.desktop";
      "image/heic" = "imv.desktop";
      "image/jxl" = "imv.desktop";
      "image/bmp" = "imv.desktop";
      "image/tiff" = "imv.desktop";
      "image/svg+xml" = "imv.desktop";
      "image/x-icon" = "imv.desktop";
    }
    # video et audio : mpv
    // lib.genAttrs [
      "video/mp4"
      "video/x-matroska"
      "video/webm"
      "video/quicktime"
      "video/x-msvideo"
      "video/mpeg"
      "video/ogg"
      "video/x-flv"
      "audio/mpeg"
      "audio/flac"
      "audio/ogg"
      "audio/opus"
      "audio/x-vorbis+ogg"
      "audio/wav"
      "audio/x-wav"
      "audio/mp4"
      "audio/aac"
      "audio/webm"
    ] (_: "mpv.desktop")
    // {
      # pdf : darkline
      "application/pdf" = "anomaly.darkline.desktop";
      # texte brut et markdown : zed (evite qu'onlyoffice prenne text/markdown)
      "text/plain" = "dev.zed.Zed.desktop";
      "text/markdown" = "dev.zed.Zed.desktop";
      # dossiers : dolphin
      "inode/directory" = "org.kde.dolphin.desktop";
      # navigateur : brave
      "x-scheme-handler/http" = "brave-browser.desktop";
      "x-scheme-handler/https" = "brave-browser.desktop";
      "text/html" = "brave-browser.desktop";
    };
}
