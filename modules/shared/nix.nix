# module: shared/nix
# reglages nix communs a nixos et nix-darwin.
# dates et persistent restent dans modules/core/system.nix : ce sont des
# options systemd, retirees par nix-darwin (mkRemovedOptionModule).
{ lib, ... }:

{
  nixpkgs.config.allowUnfree = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # cache de l'input llm-agents (codex, hermes desktop) : sans lui, ces
    # paquets se compileraient en local. paquets signes par numtide.
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  nix.gc = {
    automatic = true;
    options = lib.mkDefault "--delete-older-than 7d";
  };
}
