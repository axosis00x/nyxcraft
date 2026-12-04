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
    ./spicetify.nix
    inputs.zen-browser.homeModules.twilight
    inputs.luciole.homeModules.default
  ];
  config = lib.mkIf cfg.enable {
    programs.zen-browser.enable = true;
    programs.luciole.enable = true;

    home.packages = with pkgs; [
      vesktop
      switcheroo
      localsend
      obs-studio
      mission-center
      proton-authenticator
      proton-vpn
      wireguard-tools
      (callPackage ./helium.nix { })
      libreoffice-stable
      zathura
      zathuraPkgs.zathura_pdf_poppler
      obsidian
      blanket
      nautilus
      nwg-look
      gnome-disk-utility
    ];
  };
}
