{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.userSettings.wayclick;
  python = pkgs.python3.withPackages (ps: [
    ps.evdev
    ps.pygame-ce
  ]);
in
{
  options.userSettings.wayclick = {
    enable = lib.mkEnableOption "wayclick keyboard sounds";
  };
  config = lib.mkIf cfg.enable {
    home.packages = [
      (pkgs.writeShellScriptBin "wayclick-python" ''exec ${python}/bin/python "$@"'')
    ];
  };
}
