# module: desktop/audio
# pipewire + rtkit (pulseaudio disabled)
{
  username,
  ...
}:

{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # nixos pose deja les limites pam (rtprio 95, memlock 4 go) pour @pipewire :
  # sans ce groupe, bitwig reste en priorite normale.
  users.users.${username}.extraGroups = [ "pipewire" ];
}
