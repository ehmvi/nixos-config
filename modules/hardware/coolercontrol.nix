# module: hardware/coolercontrol
# courbes de ventilo, demon coolercontrold
{ ... }:

{
  programs.coolercontrol.enable = true;
  # le pilote nct6775 coute ~40 ms de noyau par lecture : a 5 s (max du demon),
  # on reduit encore la charge cpu. liquidctl ne voit ici que le controleur aura
  # led (deja eteint par rgb-off.nix), sans aucun ventilo ni sonde : le couper
  # evite le demon python liqctld. startup_delay = 0 retire 2 s du chemin critique
  # du boot (nct6775 et nvidia sont deja charges par systemd-modules-load).
  # le demon garde son config.toml dans /etc, modifiable depuis son interface : on ne
  # touche qu'a ces cles, a chaque demarrage. on efface commentaire et cle avant de
  # les remettre une fois, sinon un doublon empecherait le demarrage.
  systemd.services.coolercontrold.preStart = ''
    if [ -f /etc/coolercontrol/config.toml ]; then
      sed -i -E \
        -e '/^#? *(poll_rate|liquidctl_integration|startup_delay) *=/d' \
        -e '/^\[settings\]/a poll_rate = 5.0\nliquidctl_integration = false\nstartup_delay = 0' \
        /etc/coolercontrol/config.toml || true
    fi
  '';
}
