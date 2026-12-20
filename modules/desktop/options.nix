# module: desktop/options
# options fyrr.* propres a ce depot, lues par les autres modules desktop
{
  config,
  lib,
  pkgs,
  ...
}:

let
  defaultWallpapers = import ./wallpapers.nix { inherit (pkgs) fetchurl; };
in
{
  options.fyrr.wayle.configFile = lib.mkOption {
    type = lib.types.path;
    description = "config.toml de wayle propre au host (runtime.toml reste inscriptible par wayle)";
  };

  options.fyrr.wayle.monitor = lib.mkOption {
    type = lib.types.str;
    description = "sortie du fond d'ecran dans wayle";
  };

  options.fyrr.hyprland.monitorMode = lib.mkOption {
    type = lib.types.str;
    default = "preferred";
    description = "mode d'affichage de la sortie principale";
  };

  options.fyrr.hyprland.keyboardLayout = lib.mkOption {
    type = lib.types.str;
    default = config.services.xserver.xkb.layout;
    description = "disposition clavier de la session Hyprland";
  };
  options.fyrr.hyprland.keyboardVariant = lib.mkOption {
    type = lib.types.str;
    default = config.services.xserver.xkb.variant;
    description = "variante XKB de la session Hyprland";
  };
  options.fyrr.hyprland.altLaunchers = lib.mkEnableOption "raccourcis Alt pour Dolphin et Rofi";

  options.fyrr.wallpapers = {
    desktop = lib.mkOption {
      type = lib.types.path;
      default = defaultWallpapers.desktopWallpaper;
      description = "fond d'ecran du bureau (wayle et ~/.config/hypr/wallpaper.png)";
    };
    lock = lib.mkOption {
      type = lib.types.path;
      default = defaultWallpapers.lockWallpaper;
      description = "fond de l'ecran de verrouillage et de connexion (hyprlock et sddm)";
    };
  };

  options.fyrr.hyprlock = {
    panel = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "panneau sombre derriere l'heure et le mot de passe de hyprlock, pour un fond charge";
    };
  };
}
