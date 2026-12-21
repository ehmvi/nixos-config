{
  inputs,
  lib,
  username,
  ...
}:
let
  layout = import ./disko.nix;
  disko = import inputs.disko { inherit lib; };
in
{
  # Seuls les montages entrent dans le système. Aucun script de partitionnement
  # n'est nécessaire au démarrage ou lors d'un switch.
  inherit (disko.config layout) fileSystems;
  services.btrfs.autoScrub.fileSystems = [ "/games" ];

  # Sans le Kingston, ne jamais créer les bibliothèques sur la racine.
  systemd.services.games-directories = {
    description = "Prepare game libraries on the Kingston SSD";
    wantedBy = [ "games.mount" ];
    after = [ "games.mount" ];
    bindsTo = [ "games.mount" ];
    unitConfig.ConditionPathIsMountPoint = "/games";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      install -d -m 0750 -o ${username} -g users /games/SteamLibrary /games/battlenet
    '';
  };
}
