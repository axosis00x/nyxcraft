{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.userSettings.applications;
in
{
  options = {
    userSettings.applications = {
      enable = lib.mkEnableOption "Enable applications apps";
    };
  };
  imports = [
    # ./spicetify.nix
    inputs.zen-browser.homeModules.twilight
    inputs.luciole.homeModules.default
    inputs.helium-flake.homeModules.default
    inputs.sonora.homeModules.default
    inputs.klick.homeModules.default
  ];
  config = lib.mkIf cfg.enable {
    programs.zen-browser.enable = true;
    programs.luciole.enable = true;
    programs.helium.enable = true;
    programs.klick.enable = true;
    programs.sonora = {
      enable = true;
      settings = {
        general.provider = "youtube";
        playback.gapless = true;
        appearance.theme = "nyxcraft";
      };
    };
    home.packages = with pkgs; [
      vesktop
      switcheroo
      localsend
      obs-studio
      mission-center
      proton-authenticator
      proton-vpn
      wireguard-tools
      libreoffice-stable
      zathura
      zathuraPkgs.zathura_pdf_poppler
      obsidian
      blanket
      nwg-look
      gnome-disk-utility
    ];
  };
}
