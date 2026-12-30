{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.userSettings.looks;
  mocu-xcursor = pkgs.callPackage ./mocu-xcursor.nix { };
in
{
  options.userSettings.looks = {
    enable = lib.mkEnableOption "system looks";
  };
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      papirus-icon-theme
      mocu-xcursor
      nerd-fonts.jetbrains-mono
      nerd-fonts.departure-mono
      nerd-fonts.geist-mono
      noto-fonts-color-emoji
      material-symbols
      roboto-mono
      inter
      mononoki
      openmono-kinky
      # iosevka
      monaspace
      corefonts
      inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro
      inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-mono
      inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.ny
    ];

    # What scripts/apply-gtk.sh builds the "nyxcraft" theme from. Linked here
    # instead of installed, so theme switchers only list nyxcraft.
    xdg.dataFile."nyxcraft/gtk-base".source = "${pkgs.adw-gtk3}/share/themes/adw-gtk3-dark";

    fonts.fontconfig.enable = true;

    home.pointerCursor = {
      enable = true;
      gtk.enable = true;
      x11.enable = true;
      package = mocu-xcursor;
      name = "Mocu-Black-Right";
      size = 24;
    };

    qt = {
      enable = true;
      platformTheme.name = "qtct";
    };
    gtk = {
      enable = true;
      cursorTheme = {
        name = "Mocu-Black-Right";
        size = 24;
        package = mocu-xcursor;
      };
    };
  };
}
