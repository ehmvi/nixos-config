# Uniquement pour checks.aarch64-linux.sommei-vm, jamais pour nixos-rebuild.
{
  nixpkgs.hostPlatform = "aarch64-linux";
  boot.loader.systemd-boot.enable = true;
  fileSystems."/" = {
    device = "/dev/disk/by-label/test-root";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/test-efi";
    fsType = "vfat";
  };
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;
  services.xserver.xkb = {
    layout = "fr";
    variant = "mac";
  };
  users.users.vm = {
    isNormalUser = true;
    description = "VM";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };
  system.stateVersion = "26.11";
}
