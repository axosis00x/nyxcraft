{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.userSettings.coding;
in
{
  options.userSettings.coding = {
    enable = lib.mkEnableOption "coding";
  };
  imports = [
    inputs.blood.homeManagerModules.default
  ];
  config = lib.mkIf cfg.enable {
    programs.blood.enable = true;
    home.packages = with pkgs; [

      vim
      neovim
      zed-editor
      claude-code

      jdk21
      nodejs_26
      bun
      python3
      maven

      eww

      rustup
      clang-tools
      gcc
      cmake
      bruno
      gnumake
      nixd
      nil
      pkgs.go
      pkgs.gopls
      pkgs.gotools
      uv
      qt6.qtdeclarative

      prettierd
      prettier
      google-java-format
      ruff
      shfmt
      stylua
      taplo
      nixfmt
    ];
  };
}
