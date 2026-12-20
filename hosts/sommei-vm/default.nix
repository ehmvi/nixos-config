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
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;
  fyrr.wayle.monitor = "Virtual-1";
}
