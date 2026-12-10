{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.userSettings.coding;
in
{
  options.userSettings.coding = {
    enable = lib.mkEnableOption "coding";
  };
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [

      vim
      neovim
      zed-editor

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

    programs.pay-respects = {
      enable = true;
      enableZshIntegration = true;
      options = [
        "--alias"
        "fuck"
      ];
    };
  };
}
