# module: programs/docker
# docker avec acces au gpu nvidia (games), pour local ai (local.sybilsolutions.ai)
{ username, ... }:

{
  # local ai lance chaque modele dans un conteneur (sglang, tabbyapi...).
  # le demon ne demarre qu'au premier appel (socket), pas au boot.
  virtualisation.docker = {
    enable = true;
    enableOnBoot = false;
    # json-file (le defaut) n'a pas de limite de taille. journald applique
    # celle de modules/core/system.nix (256 mo). docker logs marche toujours.
    daemon.settings.log-driver = "journald";
  };

  # genere la spec cdi du gpu (/var/run/cdi) et active cdi dans docker (>= 25).
  # test : docker run --rm --gpus device=0 ubuntu nvidia-smi
  # sinon : docker run --rm --device nvidia.com/gpu=all ubuntu nvidia-smi
  hardware.nvidia-container-toolkit.enable = true;

  # local ai appelle docker sans sudo. le groupe docker vaut root :
  # il peut monter / dans un conteneur.
  users.users.${username}.extraGroups = [ "docker" ];
}
