# L'installateur a deja defini les disques, le chargeur et le compte.
{
  config,
  lib,
  modulesPath,
  username,
  ...
}:
{
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
    ../../modules/profiles/macbook.nix
  ];

  assertions = [
    {
      assertion =
        config.users.users.${username}.isNormalUser
        && builtins.elem "wheel" config.users.users.${username}.extraGroups;
      message = "sommei-vm attend le compte vm administrateur de l'installation NixOS.";
    }
  ];

  networking.hostName = lib.mkForce "sommei-vm";
  # L'installation UTM active Plasma et SDDM. Garder SDDM pour Hyprland
  # sans modifier la generation Plasma sur laquelle la VM redemarre apres test.
  services.desktopManager.plasma6.enable = lib.mkForce false;
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;
  # dans utm, certaines combinaisons avec commande n'arrivent pas jusqu'au bureau
  fyrr.hyprland.altLaunchers = true;
  fyrr.wayle.monitor = "Virtual-1";
}
