# module: desktop/audio
# pipewire + rtkit (pulseaudio disabled)
{
  username,
  lib,
  pkgs,
  ...
}:

{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = lib.mkDefault pkgs.stdenv.hostPlatform.isx86_64;
    pulse.enable = true;
    # pas de jack.enable : nixpkgs le deprecie (LD_LIBRARY_PATH global). bitwig
    # passe par pulse. pour jack au besoin : pw-jack, dans pipewire.jack (non installe).
  };

  # nixos pose deja les limites pam (rtprio 95, memlock 4 go) pour @pipewire :
  # sans ce groupe, bitwig reste en priorite normale.
  users.users.${username}.extraGroups = [ "pipewire" ];
}
