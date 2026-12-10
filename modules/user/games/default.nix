{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.userSettings.games;
  polymcGameWrapper = pkgs.writeShellScriptBin "polymc-game-wrapper" ''
    export LD_PRELOAD=/run/current-system/sw/lib/libSDL3.so
    export ALSOFT_DRIVERS=pulse
    exec "$@"
  '';
in
{
  options.userSettings.games = {
    enable = lib.mkEnableOption "gaming tools";
  };
  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.lutris
      pkgs.umu-launcher
      pkgs.steam
      polymcGameWrapper
      (inputs.polymc.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
        gamemodeSupport = pkgs.stdenv.hostPlatform.isLinux;
      })
    ];
  };
}
