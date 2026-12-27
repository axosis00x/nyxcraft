{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.userSettings.games;
  polymcPackages = inputs.polymc.packages.${pkgs.stdenv.hostPlatform.system};
  polymcUnwrapped = polymcPackages.polymc-unwrapped.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.libarchive ];
  });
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
      (polymcPackages.default.override {
        polymc-unwrapped = polymcUnwrapped;
        gamemodeSupport = pkgs.stdenv.hostPlatform.isLinux;
      })
    ];
  };
}
