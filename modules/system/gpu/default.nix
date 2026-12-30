{
  lib,
  config,
  pkgs,
  settings,
  ...
}:
let
  cfg = config.systemSettings.gpu;
in
{
  options = {
    systemSettings.gpu = {
      enable = lib.mkEnableOption "Enable NVIDIA Optimus (Intel + NVIDIA hybrid) graphics";
    };
  };
  config = lib.mkIf cfg.enable {
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = [ pkgs.intel-media-driver ];
    };
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      modesetting.enable = true;
      powerManagement.enable = true;
      open = false;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      prime = {
        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
        inherit (settings) intelBusId nvidiaBusId;
      };
    };
  };
}
