{
  lib,
  pkgs,
  settings,
  ...
}:
let
  linux_7_3_7 = pkgs.linux_7_3.override {
    argsOverride = {
      version = "7.3.7";
      modDirVersion = "7.3.7";
      src = pkgs.fetchurl {
        url = "mirror://kernel/linux/kernel/v7.x/linux-7.3.7.tar.xz";
        hash = "sha256-xMu5DBL5DVnkkyC5qwtee33gwV3Vbt5bwMgboWsw5Z0=";
      };
    };
  };
in
{
  options.systemSettings = {
    users = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Users to configure via home-manager.";
    };
  };
  imports = [
    ../system/services
    ../system/gpu
    ../system/storage
    ../system/virtualization
    ../system/sddm
  ];
  config = {
    boot.kernelPackages = pkgs.linuxPackagesFor linux_7_3_7;

    systemSettings.users = [ settings.username ];
    systemSettings.services.enable = true;
    systemSettings.gpu.enable = settings.nvidiaOptimus;
    systemSettings.storage.enable = settings.dataDrive;
    systemSettings.virtualization.enable = settings.features.virtualization;
    systemSettings.sddm.enable = true;

    services.journald.settings.Journal.Storage = "persistent";
    services.gnome.gnome-keyring.enable = true;
    services.displayManager.ly.enable = false;
    security.pam.services.ly.enableGnomeKeyring = true;
    security.polkit.enable = true;
    environment.sessionVariables.RES_OPTIONS = "no-aaaa";

    boot.loader =
      if settings.boot.loader == "grub" then
        {
          grub.enable = true;
          grub.device = settings.boot.grubDevice;
        }
      else
        {
          systemd-boot.enable = true;
          efi.canTouchEfiVariables = true;
          efi.efiSysMountPoint = settings.boot.efiMount;
        };

    services.spice-vdagentd.enable = settings.vm or false;
    services.qemuGuest.enable = settings.vm or false;
    environment.systemPackages = [
      pkgs.sdl3.lib
    ]
    ++ lib.optional (settings.vm or false) pkgs.spice-vdagent;
    networking.hostName = settings.hostname;
    networking.networkmanager.enable = true;
    time.timeZone = settings.timezone;
    systemd.tmpfiles.rules = [ "L+ /usr/share/zoneinfo - - - - /etc/zoneinfo" ];
    i18n.defaultLocale = "en_US.UTF-8";
    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };

    users.users.${settings.username} = {
      isNormalUser = true;
      description = settings.fullName;
      extraGroups = [
        "networkmanager"
        "wheel"
        "input"
      ];
      shell = pkgs.zsh;
    };

    nixpkgs.config = {
      allowUnfree = true;
      permittedInsecurePackages = [
        "pnpm-10.29.2"
        "electron-40.10.5"
      ];
    };

    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    nix.settings.auto-optimise-store = true;

    programs.hyprland = {
      enable = true;
      xwayland.enable = true;
      withUWSM = true;
    };

    programs.zsh.enable = true;
    programs.dconf.enable = true;
    system.stateVersion = settings.stateVersion;
    programs.nix-ld.enable = true;
  };
}
