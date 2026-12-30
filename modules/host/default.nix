{
  config,
  lib,
  settings,
  ...
}:
let
  hostHome = ../../hosts + "/${settings.hostname}/home.nix";
in
{
  imports = [
    ./configuration.nix
  ];

  config = {
    home-manager.users = builtins.listToAttrs (
      map (user: {
        name = user;
        value = {
          imports = [
            ./home.nix
            ../user
          ]
          ++ lib.optional (builtins.pathExists hostHome) hostHome;
          home.username = user;
          home.homeDirectory = config.users.users.${user}.home;
          programs.ssh.settings."github.com" = {
            Hostname = "github.com";
            User = "git";
            IdentityFile = settings.ssh.githubIdentityFile;
            IdentitiesOnly = true;
          };
        };
      }) config.systemSettings.users
    );
  };
}
