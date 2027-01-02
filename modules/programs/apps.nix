# module: programs/apps
# general graphical apps (browser, file manager, media, terminals, editors, chat)
{
  pkgs,
  lib,
  inputs,
  ...
}:

{
  environment.systemPackages = with pkgs; [
    bitwarden-desktop
    # expose le document web sur AT-SPI pour que hex reconnaisse les sites
    # (x.com, reddit.com, github.com) dans ses modes de dictee
    (brave.override { commandLineArgs = "--force-renderer-accessibility"; })
    # ardia : navigateur chromium (sidebar facon arc), flake amont. sommei prend le cask.
    inputs.ardia.packages.${pkgs.stdenv.hostPlatform.system}.default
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
    # darkline : lecteur et editeur pdf natif (app bureau et cli). sommei prend darkline-darwin.nix
    (callPackage ../../pkgs/darkline.nix { })
    # tern : terminal multiplexeur natif (stencil labs), archive officielle
    (callPackage ../../pkgs/tern.nix { })
    super-productivity # taches et suivi du temps
    obs-studio
    ente-auth
    gajim
    mumble # chat vocal
    signal-desktop
    equibop # client Discord principal, session/config séparées de Vesktop (voulu)
    vesktop # 2e client Discord, session/config séparées d'Equibop (voulu)
    wezterm
    zed-editor
    # t3 code : interface pour les agents.
    # gh et git restent. games seulement (ce module n'est pas
    # importe par sommei, qui prend le cask).
    # la voix charge koffi et ggml par dlopen. le runpath d'electron ne
    # resout pas leurs dependances, d'ou "Voice input failed" sans
    # libstdc++ ni libvulkan.
    (
      let
        t3 = t3code.override {
          enableClaude = false;
          enableCodex = false;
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
