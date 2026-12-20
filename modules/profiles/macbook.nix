# Bureau du portable. Disques, noyau et services materiels restent dans l'hote.
{ pkgs, username, ... }:
{
  imports = [
    ../shared/nix.nix
    ../desktop
    ../programs/cli.nix
    ../programs/media.nix
  ];

  nixpkgs.hostPlatform = "aarch64-linux";
  fyrr.wayle.configFile = ../../config/wayle/config-games.toml;
  fyrr.wallpapers.desktop = ../../hosts/games/wallpaper.jpg;
  fyrr.wallpapers.lock = ../../hosts/games/lockscreen.jpg;
  fyrr.hyprlock.panel = true;

  programs.git.enable = true;
  programs.firefox.enable = true;
  programs.nushell.enable = true;
  environment.shells = [ pkgs.nushell ];
  users.users.${username}.shell = pkgs.nushell;
  services.udisks2.enable = true;
  services.hypridle.enable = true;

  environment.systemPackages = with pkgs; [
    wezterm
    kdePackages.dolphin
    kdePackages.kio
    kdePackages.kio-extras
    fastfetch
    neovim
    mesa-demos
    moonlight-qt
  ];
}
