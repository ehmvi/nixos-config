# module: desktop/hjem
# declarative dotfiles for the main user (username, symlinks via hjem)
{
  config,
  lib,
  pkgs,
  theme,
  username,
  ...
}:

let
  # "#rrggbb" -> "rrggbb"
  hex = c: builtins.substring 1 6 c;

  # wezterm utilise remilia sur games ; le reste du bureau garde theme
  weztermTheme = import ../../theme.nix { variant = "remilia"; };

  # fonds partages avec sddm.nix (options fyrr.wallpapers)
  lockWallpaper = config.fyrr.wallpapers.lock;
  desktopWallpaper = config.fyrr.wallpapers.desktop;

  # wayle recoit le chemin du store : nouveau fond = nouveau chemin, applique sans
  # reconnexion (wayle relit sa config tout seul).
  # la section [styling] vient de theme.nix.
  wayleConfig = pkgs.writeText "wayle-config.toml" (
    builtins.replaceStrings [ "/home/${username}/.config/hypr/wallpaper.png" ] [ "${desktopWallpaper}" ]
      (builtins.readFile config.fyrr.wayle.configFile)
    + ''

      [styling]
      theme-provider = "wayle"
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

  # themes discord : base de mise en page ramiel copiee dans config/discord/ramiel.css,
  # avec les palettes de config/discord.
  mkStCatherine = name: description: palettes: ''
    /**
     * @name ${name}
     * @description ${description}
     * @author fyrr
     * @version 0.1.0
    */

    ${builtins.readFile ../../config/discord/ramiel.css}
    ${lib.concatMapStringsSep "\n" theme.render palettes}
  '';
  discordThemes = builtins.mapAttrs pkgs.writeText {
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
  };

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
        active_border = "rgb(${hex theme.accentHex})",
        inactive_border = "rgb(${hex theme.palette.surface0})",
    }
  '';

  # wezterm.lua généré depuis theme.nix — plus de couleurs en dur
  weztermLua = pkgs.writeText "wezterm.lua" ''
    -- wezterm.lua — theme "${weztermTheme.variant}" (serial experiments lain)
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

    -- couleurs : palette ${weztermTheme.variant} + les 16 ANSI
    config.colors = {
      foreground = '${weztermTheme.palette.text}',
      background = '${weztermTheme.palette.base}',
      cursor_bg = '${weztermTheme.accentHex}',
      cursor_border = '${weztermTheme.accentHex}',
      cursor_fg = '${weztermTheme.palette.crust}',
      selection_bg = '${weztermTheme.palette.surface1}',
      selection_fg = '${weztermTheme.palette.text}',
      ansi = {
        '${builtins.elemAt weztermTheme.ansi16 0}', '${builtins.elemAt weztermTheme.ansi16 1}', '${builtins.elemAt weztermTheme.ansi16 2}', '${builtins.elemAt weztermTheme.ansi16 3}',
        '${builtins.elemAt weztermTheme.ansi16 4}', '${builtins.elemAt weztermTheme.ansi16 5}', '${builtins.elemAt weztermTheme.ansi16 6}', '${builtins.elemAt weztermTheme.ansi16 7}',
      },
      brights = {
        '${builtins.elemAt weztermTheme.ansi16 8}', '${builtins.elemAt weztermTheme.ansi16 9}', '${builtins.elemAt weztermTheme.ansi16 10}', '${builtins.elemAt weztermTheme.ansi16 11}',
        '${builtins.elemAt weztermTheme.ansi16 12}', '${builtins.elemAt weztermTheme.ansi16 13}', '${builtins.elemAt weztermTheme.ansi16 14}', '${builtins.elemAt weztermTheme.ansi16 15}',
      },
      tab_bar = {
        background = '${weztermTheme.palette.crust}',
        active_tab = { bg_color = '${weztermTheme.accentHex}', fg_color = '${weztermTheme.palette.crust}' },
        inactive_tab = { bg_color = '${weztermTheme.palette.base}', fg_color = '${weztermTheme.palette.subtext0}' },
        inactive_tab_hover = { bg_color = '${weztermTheme.palette.surface1}', fg_color = '${weztermTheme.palette.text}' },
        new_tab = { bg_color = '${weztermTheme.palette.crust}', fg_color = '${weztermTheme.palette.subtext0}' },
        new_tab_hover = { bg_color = '${weztermTheme.palette.surface1}', fg_color = '${weztermTheme.palette.text}' },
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

      ".config/vesktop/themes/st-catherine.theme.css".source = discordThemes."st-catherine.theme.css";

      # equibop en rose, pour distinguer les deux clients.
      # clobber : remplace une copie posee a la main
      ".config/equibop/themes/st-catherine-rose.theme.css" = {
        source = discordThemes."st-catherine-rose.theme.css";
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

      ".config/rofi/config.rasi".text = theme.render ../../config/rofi/config.rasi;

      # theme t3 code : copie et pas lien symbolique, t3 code ouvre les themes
      # avec O_NOFOLLOW et ignore silencieusement les liens
      ".t3/userdata/themes/st-catherine.json" = {
        type = "copy";
        permissions = "644";
        source = ../../config/t3code/st-catherine.json;
        clobber = true;
      };
    };
  };
}
