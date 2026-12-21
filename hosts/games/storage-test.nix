{ inputs, pkgs }:
let
  layout = import ./disko.nix;
  provisionLayout = pkgs.lib.recursiveUpdate layout {
    disko.devices.disk.kingston.destroy = true;
  };
  inherit (layout.disko.devices.disk.kingston) device;
  disko = import inputs.disko {
    inherit (pkgs) lib;
    rootMountPoint = "/run/disko-kingston";
    checked = true;
  };
  provision = disko._cliDestroyFormatMount provisionLayout pkgs;
  storage = import ./storage.nix {
    inherit inputs;
    inherit (pkgs) lib;
    username = "player";
  };
in
pkgs.testers.runNixOSTest {
  name = "games-storage";
  nodes.machine = {
    virtualisation = {
      emptyDiskImages = [
        256
        512
      ];
      inherit (storage) fileSystems;
      memorySize = 1024;
      cores = 1;
    };
    users.users.player.isNormalUser = true;
    inherit (storage) systemd;
    services.btrfs.autoScrub = storage.services.btrfs.autoScrub // {
      enable = true;
    };
    environment.systemPackages = [
      pkgs.gptfdisk
      pkgs.btrfs-progs
    ];
  };

  testScript = ''
    machine.start(allow_reboot=True)
    machine.wait_for_unit("multi-user.target")
    machine.fail("mountpoint -q /games")
    machine.succeed("test ! -e /games/SteamLibrary && test ! -e /games/battlenet")

    # Disque témoin et quatre partitions factices sur l'autre disque.
    machine.succeed("sgdisk -n 1:0:0 /dev/vdb && udevadm settle")
    machine.succeed("mkdir -p /mnt && mkfs.btrfs /dev/vdb1 && mount /dev/vdb1 /mnt")
    machine.succeed("echo witness > /mnt/keep && mount -o remount,ro /dev/vdb1 /mnt")
    machine.succeed("sha256sum /dev/vdb > /tmp/witness")
    machine.succeed("sgdisk -n 1:0:+64M -t 1:ef00 -n 2:0:+16M -t 2:0c01 -n 3:0:+256M -t 3:0700 -n 4:0:0 -t 4:2700 /dev/vdc && udevadm settle")
    machine.succeed("mkdir -p /dev/disk/by-id && ln -s /dev/vdc ${device}")
    machine.fail("echo no | ${provision}/bin/disko-destroy-format-mount")
    machine.succeed("test -b /dev/vdc4")
    machine.succeed("echo yes | ${provision}/bin/disko-destroy-format-mount")
    machine.succeed("mountpoint /mnt && grep -qx witness /mnt/keep && sha256sum -c /tmp/witness")
    machine.succeed("test ! -b /dev/vdc2 && findmnt -M /run/disko-kingston/games -S /dev/vdc1 -t btrfs")
    machine.succeed("umount /run/disko-kingston/games && systemctl start games.mount")
    machine.wait_for_unit("games-directories.service")
    machine.succeed("su -s /bin/sh player -c 'touch /games/SteamLibrary/check /games/battlenet/check'")
    machine.reboot()
    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("games-directories.service")
    machine.succeed("findmnt -M /games -S /dev/vdc1 -t btrfs && test -f /games/SteamLibrary/check && test -f /games/battlenet/check")
    machine.succeed("systemctl stop games.mount && test ! -e /games/SteamLibrary && test ! -e /games/battlenet")
  '';
}
