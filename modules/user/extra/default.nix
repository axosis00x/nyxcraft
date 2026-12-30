{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.userSettings.extra;
in
{
  options.userSettings.extra = {
    enable = lib.mkEnableOption "extra utilities";
  };

  imports = [
    inputs.moomer.homeModules.default
  ];

  config = lib.mkIf cfg.enable {
    programs.moomer = {
      enable = true;
      package = inputs.moomer.packages.${pkgs.stdenv.hostPlatform.system}.default;
    };
    home.packages =
      with pkgs;
      [
        asciiquarium-transparent
        btop
        cava
        cmatrix
        fortune
        toilet
        lolcat
        cowsay
        fastfetch
        htop
        pokeget-rs
        pipes-rs
        nitch
        peaclock
        cbonsai
      ]
      ++ [ inputs.momoi-say.packages.${pkgs.stdenv.hostPlatform.system}.default ];
  };
}
