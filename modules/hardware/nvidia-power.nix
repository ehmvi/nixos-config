# module: hardware/nvidia-power
# limite de puissance de la rtx 4070 : 170 w au lieu de 200 w
# moins de chaleur et de bruit pour une perte de perf quasi nulle
{ config, ... }:

{
  # 170 w est regle pour la rtx 4070 de games, avec le pilote de nvidia.nix.
  # importe ailleurs, nvidia-smi -pl echouerait ou brimerait une autre carte.
  assertions = [
    {
      assertion = config.networking.hostName == "games";
      message = "modules/hardware/nvidia-power.nix fixe 170 w pour la rtx 4070 : games seulement.";
    }
    {
      assertion = builtins.elem "nvidia" config.services.xserver.videoDrivers;
      message = "modules/hardware/nvidia-power.nix demande le pilote nvidia (modules/hardware/nvidia.nix).";
    }
  ];

  # garde le pilote chargé en permanence, sinon la limite peut être perdue
  hardware.nvidia.nvidiaPersistenced = true;

  # applique la limite au demarrage et apres chaque sortie de veille :
  # le pilote remet la limite par defaut (200 w) au reveil.
  systemd.services.nvidia-power-limit = {
    description = "limite de puissance gpu (170 w)";
    wantedBy = [
      "multi-user.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    after = [
      "nvidia-persistenced.service"
      "systemd-suspend.service"
      "systemd-hibernate.service"
      "systemd-hybrid-sleep.service"
      "systemd-suspend-then-hibernate.service"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${config.hardware.nvidia.package.bin}/bin/nvidia-smi -pl 170";
    };
  };
}
