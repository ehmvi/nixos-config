# module: desktop/hjem
# declarative dotfiles for the main user (username, symlinks via hjem)
{
  config,
  inputs,
  lib,
  pkgs,
  theme,
  username,
  ...
}:

let
  # "#rrggbb" -> "rrggbb"
  hex = c: builtins.substring 1 6 c;

  # fonds partages avec sddm.nix (options fyrr.wallpapers, defauts dans wallpapers.nix)
  lockWallpaper = config.fyrr.wallpapers.lock;
  desktopWallpaper = config.fyrr.wallpapers.desktop;
  nvidia = builtins.elem "nvidia" config.services.xserver.videoDrivers;
  mpvConf =
    if nvidia then
      ../../config/mpv/mpv.conf
    else
      builtins.toFile "mpv.conf" ''
        vo=gpu-next
        gpu-api=auto
        hwdec=auto-safe
        alang=jpn,ja,eng,en,fre,fra,fr
        slang=fre,fra,fr,eng,en
        sub-auto=fuzzy
        save-position-on-quit=yes
        osc=no
        osd-bar=no
      '';

  # wayle ne relance matugen que si le chemin du fond change, pas son contenu.
  # on lui donne donc le chemin du store : nouveau fond = nouveau chemin = nouvelles couleurs,
  # sans reconnexion (wayle relit sa config tout seul).
  # la section [styling] vient de theme.nix, commune aux deux hosts. matugen ne la remplace
  # a l'execution que si le variant est dynamique (ramiel).
  wayleConfig = pkgs.writeText "wayle-config.toml" (
    builtins.replaceStrings
      [ "@monitor@" "@wallpaper@" ]
      [ config.fyrr.wayle.monitor "${desktopWallpaper}" ]
      (builtins.readFile config.fyrr.wayle.configFile)
    + ''

      [styling]
      theme-provider = "${if theme.dynamic then "matugen" else "wayle"}"
      rounding = "none"

      [styling.palette]
      bg = "${theme.palette.base}"
      surface = "${theme.palette.surface0}"
      elevated = "${theme.palette.surface1}"
      fg = "${theme.palette.text}"
      fg-muted = "${theme.palette.subtext0}"
      primary = "${theme.accentHex}"
      red = "${theme.palette.red}"
      yellow = "${theme.palette.yellow}"
      green = "${theme.palette.green}"
      blue = "${theme.palette.blue}"
    ''
  );

  # themes discord : depot ehmvi/ramiel (entree flake), un fichier par variante.
  # st-catherine reprend sa structure (src/ramiel.css), avec ses propres palettes.
  stCatherine = theme.variant == "st-catherine";
  mkStCatherine = name: description: palettes: ''
    /**
     * @name ${name}
     * @description ${description}
     * @author fyrr
     * @version 0.1.0
    */

    ${builtins.readFile "${inputs.ramiel}/src/ramiel.css"}
    ${lib.concatMapStringsSep "\n" theme.render palettes}
  '';
  discordThemes = builtins.mapAttrs pkgs.writeText (
    import "${inputs.ramiel}/themes.nix"
    // lib.optionalAttrs stCatherine {
      "st-catherine.theme.css" =
        mkStCatherine "St Catherine" "or et lie-de-vin, la sainte catherine de marinari."
          [
            ../../config/discord/st-catherine.css
          ];
      "st-catherine-rose.theme.css" =
        mkStCatherine "St Catherine (rose)"
          "St Catherine en rose, pour distinguer un 2e client d un coup d oeil."
          [
            ../../config/discord/st-catherine.css
            ../../config/discord/st-catherine-rose.css
          ];
    }
  );
  # variant sans theme discord a lui (blood, copland) : ramiel
  vesktopTheme =
    let
      own = "${theme.variant}.theme.css";
    in
    if discordThemes ? ${own} then own else "ramiel.theme.css";
  equibopTheme = if stCatherine then "st-catherine-rose.theme.css" else "ramiel-orange.theme.css";

  # hyprlock.conf généré depuis theme.nix — plus de couleurs en dur
  hyprlockConf = pkgs.writeText "hyprlock.conf" ''
    background {
        monitor =
        path = ${lockWallpaper}
        blur_passes = 0
        zindex = -2
    }
    ${hyprlockPanel}
    input-field {
        monitor =
        size = 300, 60
        position = 0, 0
        halign = center
        valign = center
        outline_thickness = 2
        rounding = 0
        dots_center = true
        fade_on_empty = false
        placeholder_text = <span foreground="##${hex theme.palette.subtext0}">Password...</span>
        font_color = rgb(${hex theme.palette.text})
        inner_color = rgb(${hex theme.palette.base})
        # bordure du champ de mot de passe : l'accent, comme la bordure active de hyprland
        outer_color = rgb(${hex theme.accentHex})
        check_color = rgb(${hex theme.palette.green})
        fail_color = rgb(${hex theme.palette.red})
        shadow_passes = 2
    }

    label {
        monitor =
        # variable interne : pas de shell lance a chaque seconde
        text = $TIME
        color = rgb(${hex theme.accentHex})
        font_size = 24
        font_family = JetBrainsMono Nerd Font
        position = 0, 110
        halign = center
        valign = center
    }

    label {
        monitor =
        # date : cmd[] lance un /bin/sh, une fois par minute et non par seconde
        text = cmd[update:60000] ${pkgs.coreutils}/bin/date +'%A %-d %B'
        color = rgb(${hex theme.palette.subtext1})
        font_size = 13
        font_family = JetBrainsMono Nerd Font
        position = 0, 65
        halign = center
        valign = center
    }
  '';

  # panneau derriere l'heure, la date et le champ (option fyrr.hyprlock.panel).
  # zindex entre le fond et les labels.
  hyprlockPanel = lib.optionalString config.fyrr.hyprlock.panel ''

    shape {
        monitor =
        size = 360, 216
        position = 0, 48
        halign = center
        valign = center
        color = rgba(${hex theme.palette.base}e6)
        rounding = 0
        border_size = 2
        border_color = rgb(${hex theme.palette.surface0})
        zindex = -1
    }
  '';

  # hypr-theme.lua généré depuis theme.nix — couleurs de bordure pour hyprland.lua
  hyprThemeLua = pkgs.writeText "hypr-theme.lua" ''
    -- hypr-theme.lua — variant "${theme.variant}"
    -- généré par nix depuis theme.nix, ne pas éditer à la main
    return {
        monitor_mode = ${builtins.toJSON config.fyrr.hyprland.monitorMode},
        kb_layout = ${builtins.toJSON config.fyrr.hyprland.keyboardLayout},
        kb_variant = ${builtins.toJSON config.fyrr.hyprland.keyboardVariant},
        alt_launchers = ${builtins.toJSON config.fyrr.hyprland.altLaunchers},
        -- vm utm : agent spice de session (presse-papiers partage avec macos)
        spice_agent = ${builtins.toJSON config.services.spice-vdagentd.enable},
        -- vrai : hyprland.lua prefere les couleurs du fond (matugen-colors.lua)
        dynamic = ${if theme.dynamic then "true" else "false"},
        active_border = "rgb(${hex theme.accentHex})",
        inactive_border = "rgb(${hex theme.palette.surface0})",
    }
  '';

  # wezterm.lua généré depuis theme.nix — plus de couleurs en dur
  weztermLua = pkgs.writeText "wezterm.lua" ''
    -- wezterm.lua — theme "${theme.variant}" (serial experiments lain)
    -- généré par nix depuis theme.nix, ne pas éditer à la main

    local wezterm = require 'wezterm'
    local config = wezterm.config_builder()

    -- police : jetbrainsmono nerd font (comme le reste de la config)
    config.font = wezterm.font_with_fallback {
      'JetBrainsMono Nerd Font',
      'Symbols Nerd Font',
    }
    config.font_size = 12.0
    config.line_height = 1.1

    -- fenetre
    config.window_background_opacity = 0.92
    config.window_decorations = 'NONE'
    config.window_padding = { left = 16, right = 16, top = 14, bottom = 12 }
    config.hide_tab_bar_if_only_one_tab = true
    config.use_fancy_tab_bar = false
    config.tab_bar_at_bottom = true
    -- curseur fixe : evite deux reveils gpu/compositeur par seconde au repos
    config.default_cursor_style = 'SteadyBar'
    config.cursor_blink_rate = 0
    config.max_fps = 120
    config.scrollback_lines = 10000
    config.audible_bell = 'Disabled'

    -- games : en wayland natif, wezterm ne recoit pas le clavier virtuel de
    -- sunshine (stream moonlight). on passe par xwayland, seulement la.
    if wezterm.hostname() == 'games' then
      config.enable_wayland = false
    end

    -- hyprland est tiling : sinon, en x11, zoomer (ctrl +/-) fait demander a
    -- wezterm un redimensionnement que hyprland refuse, et le rendu ne
    -- remplit plus la fenetre.
    config.adjust_window_size_when_changing_font_size = false

    -- couleurs : palette ${theme.variant} + les 16 ANSI
    config.colors = {
      foreground = '${theme.palette.text}',
      background = '${theme.palette.base}',
      cursor_bg = '${theme.accentHex}',
      cursor_border = '${theme.accentHex}',
      cursor_fg = '${theme.palette.crust}',
      selection_bg = '${theme.palette.surface1}',
      selection_fg = '${theme.palette.text}',
      ansi = {
        '${builtins.elemAt theme.ansi16 0}', '${builtins.elemAt theme.ansi16 1}', '${builtins.elemAt theme.ansi16 2}', '${builtins.elemAt theme.ansi16 3}',
        '${builtins.elemAt theme.ansi16 4}', '${builtins.elemAt theme.ansi16 5}', '${builtins.elemAt theme.ansi16 6}', '${builtins.elemAt theme.ansi16 7}',
      },
      brights = {
        '${builtins.elemAt theme.ansi16 8}', '${builtins.elemAt theme.ansi16 9}', '${builtins.elemAt theme.ansi16 10}', '${builtins.elemAt theme.ansi16 11}',
        '${builtins.elemAt theme.ansi16 12}', '${builtins.elemAt theme.ansi16 13}', '${builtins.elemAt theme.ansi16 14}', '${builtins.elemAt theme.ansi16 15}',
      },
    }

    return config
  '';
in
{
  hjem.users.${username} = {
    files = {
      ".config/hypr/hyprland.lua".source = ../../config/hypr/hyprland.lua;
      ".config/hypr/hypr-theme.lua".source = hyprThemeLua;
      ".config/hypr/hyprlock.conf".source = hyprlockConf;
      ".config/hypr/hypridle.conf".source = ../../config/hypr/hypridle.conf;
      ".config/hypr/wallpaper.png".source = desktopWallpaper;

      ".config/matugen/config.toml".source = ../../config/matugen/config.toml;
      ".config/matugen/templates/hypr-colors.lua".source = ../../config/matugen/hypr-colors.lua;
      ".config/matugen/templates/rofi-colors.rasi".source = ../../config/matugen/rofi-colors.rasi;
      ".config/matugen/templates/vesktop-colors.css".source =
        "${inputs.ramiel}/matugen/ramiel-colors.css";

      # theme vesktop : st-catherine sur games, ramiel-orange sur les autres variants, figes.
      # avec ramiel, matugen ecrit en plus ramiel-colors.theme.css, hors de hjem
      ".config/vesktop/themes/${vesktopTheme}" = {
        source = discordThemes.${vesktopTheme};
      }
      // lib.optionalAttrs (theme.variant == "ramiel-orange") {
        clobber = true;
      };

      # theme equibop : rose sur games, orange ailleurs, pour distinguer les deux clients
      # (pas de matugen ici, voulu). clobber : remplace une copie posee a la main
      ".config/equibop/themes/${equibopTheme}" = {
        source = discordThemes.${equibopTheme};
        clobber = true;
      };

      ".config/wezterm/wezterm.lua".source = weztermLua;

      # .text = theme.render : le fichier natif avec ses @cle@ remplis par theme.nix
      ".config/fastfetch/config.jsonc".text = theme.render ../../config/fastfetch/config.jsonc;

      ".config/nushell/config.nu".source = ../../config/nushell/config.nu;
      ".config/nushell/env.nu".source = ../../config/nushell/env.nu;

      ".config/starship.toml".text = theme.render ../../config/starship/starship.toml;

      # theme zed "theme.nix". settings.json reste a zed (il le reecrit) : le theme
      # se choisit une fois dans zed (theme selector: toggle)
      ".config/zed/themes/theme-nix.json".text = theme.render ../../config/zed/theme.json;

      # seul config.toml est declare : wayle regenere runtime.toml, schema.json et tombi.toml
      ".config/wayle/config.toml".source = wayleConfig;

      ".config/git/config".source = ../../config/git/config;

      ".config/satty/config.toml".source = ../../config/satty/config.toml;

      ".config/udiskie/config.yml".source = ../../config/udiskie/config.yml;

      # mpv : config, raccourcis, script-opts (uosc sur theme.nix) et shaders d'upscaling
      ".config/mpv/mpv.conf".source = mpvConf;
      ".config/mpv/input.conf".source = ../../config/mpv/input.conf;
      ".config/mpv/script-opts/uosc.conf".text = theme.render ../../config/mpv/script-opts/uosc.conf;
      ".config/mpv/script-opts/thumbfast.conf".source = ../../config/mpv/script-opts/thumbfast.conf;
      ".config/mpv/shaders".source =
        "${pkgs.mpv-shim-default-shaders}/share/mpv-shim-default-shaders/shaders";

      # memento : son mpv a lui (libmpv) lit ~/.config/memento, pas ~/.config/mpv.
      # meme mpv.conf, puis ce que memento impose : il dessine la video dans sa
      # fenetre qt en opengl (vo=libmpv, pas gpu-next/vulkan) et le decodage vulkan
      # n'a pas d'interop opengl, nvdec si. enfin le japonais (config/memento/mpv.conf).
      # mis bout a bout et pas include= : mpv lit l'include apres tout le reste du fichier
      ".config/memento/mpv.conf".text =
        builtins.readFile mpvConf
        + ''

          # --- memento ---
          vo=libmpv
          gpu-api=auto
          hwdec=${if nvidia then "nvdec" else "auto-safe"}

        ''
        + builtins.readFile ../../config/memento/mpv.conf;
      # memes raccourcis sans ceux de uosc, absent de memento (il a ses propres menus)
      ".config/memento/input.conf".text = lib.concatLines (
        lib.filter (l: !lib.hasInfix "uosc" l) (
          lib.splitString "\n" (builtins.readFile ../../config/mpv/input.conf)
        )
      );
      ".config/memento/shaders".source =
        "${pkgs.mpv-shim-default-shaders}/share/mpv-shim-default-shaders/shaders";

      # rofi : palette de theme.nix, puis celle du fond par-dessus si le variant est dynamique
      ".config/rofi/config.rasi".text =
        theme.render ../../config/rofi/config.rasi
        + lib.optionalString theme.dynamic ''

          /* couleurs du fond d ecran (generees par matugen), par-dessus celles de theme.nix */
          @import "~/.config/rofi/matugen-colors.rasi"
        '';
    }
    // lib.optionalAttrs (theme.variant == "ramiel-orange") {
      # theme t3 code : copie et pas lien symbolique, t3 code ouvre les themes
      # avec O_NOFOLLOW et ignore silencieusement les liens
      ".t3/userdata/themes/ramiel-orange.json" = {
        type = "copy";
        permissions = "644";
        source = "${inputs.ramiel}/t3code/ramiel-orange.json";
        clobber = true;
      };
    }
    // lib.optionalAttrs stCatherine {
      # copie, meme raison
      ".t3/userdata/themes/st-catherine.json" = {
        type = "copy";
        permissions = "644";
        source = ../../config/t3code/st-catherine.json;
        clobber = true;
      };
    };
  };
}
