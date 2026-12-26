# module: programs/autodeploy
# applique main sur l'hote toutes les minutes (docs/ci.md). le build de la ci
# est deja dans le store : en general, rien a compiler. la logique est dans
# autodeploy.sh, shellcheck la verifie au build.
{
  config,
  lib,
  pkgs,
  username,
  ...
}:

let
  autodeploy = pkgs.writeShellApplication {
    name = "autodeploy";
    runtimeInputs = [
      config.nix.package
      config.systemd.package
      config.services.tailscale.package
      pkgs.coreutils
      pkgs.gamemode
      pkgs.gawk
      pkgs.git
      pkgs.gnugrep
      pkgs.gnused
      pkgs.openssh
      pkgs.util-linux
    ];
    text = builtins.readFile ./autodeploy.sh;
  };
in
{
  # le depot vient de pi5 par tailscale serve, et le script lit l'etat de
  # tailscaled (GATED_UNITS) : sans tailscale, chaque passage echouerait.
  assertions = [
    {
      assertion = config.services.tailscale.enable;
      message = "modules/programs/autodeploy.nix demande services.tailscale.enable (depot sur pi5 via tailscale).";
    }
  ];

  systemd.services.autodeploy = {
    description = "applique le dernier commit de main";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    # le switch ne doit pas couper le service qui le lance
    restartIfChanged = false;
    stopIfChanged = false;
    environment = {
      REPO_URL = "ssh://git@pi5:2222/ehmvi/nixos-config.git";
      # cle de deploiement en lecture seule, hors du depot (docs/ci.md)
      SSH_KEY = "/var/lib/secrets/autodeploy-key";
      HOST = config.networking.hostName;
      DESKTOP_USER = username;
      # un switch qui les redemarre couperait l'acces a distance (moonlight,
      # threads t3 code) : il attend le prochain demarrage
      GATED_UNITS = "tailscaled.service NetworkManager.service";
      STATE_DIR = "/var/lib/autodeploy";
      # root construit sans le demon, donc sans sa priorite cpu idle
      NIX_REMOTE = "daemon";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe autodeploy;
      StateDirectory = "autodeploy";
    };
  };

  systemd.timers.autodeploy = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      # un passage sans nouveau commit coute environ 0,1 s de cpu
      OnUnitInactiveSec = "1min";
      # le defaut (1 min) doublerait l'attente
      AccuracySec = "5s";
    };
  };

  # ssh de forgejo sur pi5 (tailscale serve vers le conteneur)
  programs.ssh.knownHosts.forgejo = {
    hostNames = [ "[pi5]:2222" ];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFaC77wlpYaPu8CYsCFy93Nb9p8i7H8NQ05J/Zh9+JQU";
  };

  # filet de securite : une generation qui ne demarre pas est abandonnee
  # au profit de la precedente, sans intervention
  boot.loader.systemd-boot.bootCounting.enable = true;
}
