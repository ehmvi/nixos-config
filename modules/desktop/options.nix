# module: desktop/options
# options fyrr.* propres a ce depot, lues par les autres modules desktop
{ lib, ... }:

{
  options.fyrr.wayle.configFile = lib.mkOption {
    type = lib.types.path;
    description = "config.toml de wayle propre au host (runtime.toml reste inscriptible par wayle)";
  };

  options.fyrr.wallpapers = {
    desktop = lib.mkOption {
      type = lib.types.path;
      description = "fond d'ecran du bureau (wayle et ~/.config/hypr/wallpaper.png)";
    };
    lock = lib.mkOption {
      type = lib.types.path;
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
