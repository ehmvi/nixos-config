# module: programs/cli
# terminal tools — tmux, just, gh, fj, direnv, zoxide, carapace
{ lib, pkgs, ... }:

let
  # init nushell genere au build en autoload vendor : rien ne se relance a chaque shell.
  # nom en -init : zoxide fournit deja zoxide.nu (ses completions) au meme endroit
  nuAutoload =
    name: cmd:
    pkgs.runCommand "${name}-nushell-autoload" { } ''
      export HOME=$TMPDIR
      mkdir -p $out/share/nushell/vendor/autoload
      ${cmd} > $out/share/nushell/vendor/autoload/${name}-init.nu
    '';

  # TEMPORAIRE : fj 0.7.0 genere un parametre nushell invalide (`[OWNER]/NAME`), et nu
  # affiche une erreur a chaque ouverture. symlinkJoin evite de recompiler fj.
  # --replace-fail casse le build des que l'amont est corrige : supprimer alors ce bloc.
  # ce nom local passe avant celui de `with pkgs` plus bas
  forgejo-cli = pkgs.symlinkJoin {
    inherit (pkgs.forgejo-cli) name meta;
    paths = [ pkgs.forgejo-cli ];
    postBuild = ''
      nu=share/nushell/vendor/autoload/fj.nu
      rm $out/$nu
      substitute ${pkgs.forgejo-cli}/$nu $out/$nu --replace-fail '[OWNER]/NAME:' 'owner_name:'
    '';
  };
in
{
  environment.systemPackages = with pkgs; [
    tmux
    just
    gh
    # fj : cli forgejo, t3 code en a besoin pour creer les pull requests sur forge.fyrr.me
    forgejo-cli
    zoxide
    carapace
  ];

  # direnv + nix-direnv (actif par defaut) : un .envrc `use flake` charge le devshell
  # en entrant dans le dossier, et nix-direnv garde une racine gc pour que le gc
  # hebdomadaire ne le supprime pas. hook nushell via programs.nushell (core/users)
  programs.direnv.enable = true;

  programs.nushell.autoloads = [
    # z <motif> saute vers un dossier deja visite (zi demanderait fzf, absent)
    (nuAutoload "zoxide" "${lib.getExe pkgs.zoxide} init nushell")
    # completions de centaines de commandes externes (git, nix, systemctl...).
    # la ligne qui ajoute ~/.config/carapace/bin au PATH est retiree : au build,
    # elle pointerait vers le HOME du sandbox, et les specs perso ne servent pas ici
    (nuAutoload "carapace" "${lib.getExe pkgs.carapace} _carapace nushell | grep -v carapace/bin")
  ];
}
