{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.userSettings.hyprland;
in
{
  options.userSettings.hyprland = {
    enable = lib.mkEnableOption "Hyprland window manager";
  };
  config = lib.mkIf cfg.enable {
    home.packages =
      (with pkgs; [
        brightnessctl
        kitty
        hyprsunset
        cliphist
        wl-clipboard
        grimblast
        playerctl
        cava
        awww
        wiremix
        grim
        slurp
        quickshell
        qt6.qtimageformats
        hyprpicker
        libnotify
        hyprshade
        zenity
        matugen
        python313Packages.rembg
      ])
      ++ [
        inputs.hyprmod.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
  };
}
