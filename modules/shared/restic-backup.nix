# module: shared/restic-backup
# sauvegarde nocturne chiffree de l'historique des agents et de l'etat local
# vers pi5 (nvme) via restic + sftp, sur nixos (systemd.user) et darwin (launchd).
# mkHost importe ce module ; un hote surcharge fyrr.backup.* si besoin.
{
  config,
  lib,
  options,
  pkgs,
  username,
  ...
}:

let
  cfg = config.fyrr.backup;
  hostName = config.networking.hostName;
  resticBackup = pkgs.writeShellApplication {
    name = "restic-backup";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.gnugrep
      pkgs.openssh
      pkgs.restic
      pkgs.sqlite
    ];
    text = ''
      : "''${RESTIC_BACKUP_HOST:=${hostName}}"
      : "''${RESTIC_BACKUP_REMOTE_HOST:=${cfg.remoteHost}}"
      : "''${RESTIC_BACKUP_REMOTE_USER:=${cfg.remoteUser}}"
      : "''${RESTIC_BACKUP_REMOTE_BASE:=${cfg.remoteBase}}"
      : "''${RESTIC_BACKUP_SSH_KEY_REL:=${cfg.sshKeyRel}}"
      : "''${RESTIC_BACKUP_PASSWORD_FILE_REL:=${cfg.passwordFileRel}}"
      ${builtins.readFile ./restic-backup.sh}
    '';
  };
in
{
  options.fyrr.backup = {
    remoteHost = lib.mkOption {
      type = lib.types.str;
      default = "100.95.142.91";
      description = "adresse de pi5 pour sftp (tailscale par defaut, lan sur games)";
    };
    remoteUser = lib.mkOption {
      type = lib.types.str;
      default = "anoscetia";
      description = "compte ssh sur pi5";
    };
    remoteBase = lib.mkOption {
      type = lib.types.str;
      default = "/home/anoscetia/backups";
      description = "dossier racine des depots restic sur pi5";
    };
    sshKeyRel = lib.mkOption {
      type = lib.types.str;
      default = ".ssh/id_ed25519";
      description = "chemin de la cle ssh relatif a $HOME";
    };
    passwordFileRel = lib.mkOption {
      type = lib.types.str;
      default = ".config/restic/password";
      description = "chemin du fichier de mot de passe restic relatif a $HOME";
    };
  };

  config = lib.mkMerge [
    {
      environment.systemPackages = [
        pkgs.restic
        resticBackup
      ];
    }
    # nixos : timer utilisateur en priorite cpu et e/s idle (ne gene ni jeux ni audio)
    (lib.optionalAttrs (options ? systemd) {
      systemd.user.services.restic-backup = {
        description = "sauvegarde chiffree de l'historique des agents vers pi5";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe resticBackup;
          CPUSchedulingPolicy = "idle";
          IOSchedulingClass = "idle";
        };
      };
      systemd.user.timers.restic-backup = {
        description = "sauvegarde nocturne restic vers pi5";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "*-*-* 03:30:00";
          RandomizedDelaySec = "15m";
          Persistent = true;
        };
      };
    })
    # darwin : agent launchd utilisateur a la meme heure, en basse priorite e/s
    (lib.optionalAttrs (options ? launchd) {
      launchd.user.agents.restic-backup = {
        serviceConfig = {
          ProgramArguments = [ (lib.getExe resticBackup) ];
          StartCalendarInterval = [
            {
              Hour = 3;
              Minute = 30;
            }
          ];
          LowPriorityIO = true;
          ProcessType = "Background";
          StandardOutPath = "/Users/${username}/Library/Logs/restic-backup.log";
          StandardErrorPath = "/Users/${username}/Library/Logs/restic-backup.log";
        };
      };
    })
  ];
}
