{
  config,
  inputs,
  lib,
  pkgs,
  settings,
  ...
}:
let
  cfg = config.systemSettings.services;
  username = settings.username;
  userCfg = config.users.users.${username};
in
{
  options = {
    systemSettings.services = {
      enable = lib.mkEnableOption "Enable core system services";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.pathsToLink = [
      "/share/xdg-desktop-portal"
      "/share/applications"
    ];

    xdg.portal = {
      enable = true;
      extraPortals =
        with pkgs;
        [
          xdg-desktop-portal-hyprland
          xdg-desktop-portal-gtk
        ]
        ++ [ inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default ];
      configPackages = [ pkgs.hyprland ];
      config.hyprland = {
        default = [
          "hyprland"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [
          "luciole"
          "gtk"
        ];
      };
    };

    hardware.bluetooth.enable = true;
    services.blueman.enable = true;
    services.power-profiles-daemon.enable = true;

    services.pipewire = {
      enable = true;
      wireplumber.enable = true;
    };

    networking.firewall = {
      enable = true;
      # LocalSend receives files on this port.
      allowedTCPPorts = lib.optional settings.features.apps 53317;
      allowedUDPPorts = lib.optional settings.features.apps 53317;
    };

    services.fstrim.enable = true;
    services.earlyoom.enable = true;
    services.fwupd.enable = true;

    services.printing.enable = true;
    zramSwap.enable = true;

    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    security.rtkit.enable = true;

    services.gvfs.enable = true;
    services.udisks2.enable = true;

    services.timesyncd.enable = true;
    services.xserver.enable = true;
    services.xserver.excludePackages = [ pkgs.xterm ];

    services.openssh = {
      enable = false;
      settings.PasswordAuthentication = false;
    };

    services.mpd = {
      enable = true;
      user = username;
      settings = {
        music_directory = "${userCfg.home}/Music";
        audio_output = [
          {
            type = "pipewire";
            name = "PipeWire Output";
          }
        ];
      };
    };
    # NixOS only knows the uid when it is set by hand; the first user gets 1000.
    systemd.services.mpd.environment.XDG_RUNTIME_DIR = "/run/user/${
      toString (if userCfg.uid == null then 1000 else userCfg.uid)
    }";
  };
}
