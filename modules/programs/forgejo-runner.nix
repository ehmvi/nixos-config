# module: programs/forgejo-runner
# runner forgejo actions sur games : construit ce flake sur l'hote, sans conteneur.
# label games:host : un job `runs-on: games` tourne directement sur games avec
# le nix du systeme. ses builds passent par le demon, donc en cpu idle
# (modules/core/system.nix) : un build ne fait pas saccader un jeu.
# enregistrement, uuid et jeton : docs/ci.md. le jeton reste hors du depot.
{ config, pkgs, ... }:

let
  # adresse web de forgejo sur pi5, pas l'adresse ssh
  url = "https://forge.fyrr.me";
  # uuid du runner, donne par forgejo a sa creation. pas un secret : sans
  # le jeton, il ne permet rien.
  uuid = "e3c1d25a-9898-417a-817e-2aa5af006607";
in
{
  services.forgejo-runner.instances.games = {
    enable = true;
    settings = {
      server.connections.default = { inherit url uuid; };
      runner = {
        labels = [ "games:host" ];
        # un seul job a la fois : deux builds du systeme en parallele
        # doubleraient la ram et le disque
        capacity = 1;
      };
    };
    # lu par systemd (LoadCredential) : root seul doit pouvoir lire ce fichier
    secrets.server.connections.default.token_url = "/var/lib/secrets/forgejo-runner-games";
    # le defaut du module, plus nix et just pour les recettes du justfile.
    # node fait tourner actions/checkout.
    hostPackages = with pkgs; [
      bash
      coreutils
      curl
      gawk
      gnused
      nodejs
      wget
      config.nix.package
      just
    ];
  };
}
