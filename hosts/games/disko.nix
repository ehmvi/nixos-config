# Seul le SSD de jeux est géré par Disko. Le système reste dans hardware.nix.
let
  layout = {
    disko.devices.disk.kingston = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-KINGSTON_SKC3000S1024G_50026B76864BCF5B";
      # Disque déjà provisionné : empêche la phase destroy de Disko de l'effacer.
      destroy = false;
      content = {
        type = "gpt";
        partitions.games = {
          size = "100%";
          uuid = "3464a0b5-ebe0-42dd-b41d-b7f582973b4d";
          content = {
            type = "filesystem";
            format = "btrfs";
            mountpoint = "/games";
            mountOptions = [
              "noatime"
              "compress=zstd:1"
              "nofail"
              "x-systemd.device-timeout=5s"
            ];
          };
        };
      };
    };
  };
  inherit (layout.disko) devices;
  inherit (devices.disk) kingston;
in
# Le même contrôle s'applique à l'évaluation NixOS et au script testé en VM.
assert builtins.attrNames devices == [ "disk" ];
assert builtins.attrNames devices.disk == [ "kingston" ];
assert kingston.device == "/dev/disk/by-id/nvme-KINGSTON_SKC3000S1024G_50026B76864BCF5B";
assert kingston.destroy == false;
assert builtins.attrNames kingston.content.partitions == [ "games" ];
assert kingston.content.partitions.games.content.mountpoint == "/games";
layout
