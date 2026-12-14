# module: shared/optmem
# installe optmem (`memo` + `optmem-sync`) et synchronise ~/.optmem/memory
# avec le depot prive forgejo toutes les 5 minutes, sur nixos et nix-darwin.
# mkHost importe ce module.
{
  lib,
  options,
  pkgs,
  ...
}:

let
  optmem = pkgs.callPackage ../../pkgs/optmem.nix { };
in
{
  config = lib.mkMerge [
    {
      environment.systemPackages = [ optmem ];
    }
    # nixos : timer utilisateur systemd (silencieux si ~/.optmem/memory/.git est absent)
    (lib.optionalAttrs (options ? systemd) {
      systemd.user.services.optmem-sync = {
        description = "Sync OptMem memory store with Forgejo";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${optmem}/bin/optmem-sync";
        };
      };
      systemd.user.timers.optmem-sync = {
        description = "Periodic OptMem memory sync";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "1m";
          OnUnitActiveSec = "5m";
          Persistent = true;
        };
      };
    })
    # darwin : agent launchd utilisateur, meme frequence (300 s)
    (lib.optionalAttrs (options ? launchd) {
      launchd.user.agents.optmem-sync = {
        serviceConfig = {
          ProgramArguments = [ "${optmem}/bin/optmem-sync" ];
          RunAtLoad = true;
          StartInterval = 300;
        };
      };
    })
  ];
}
