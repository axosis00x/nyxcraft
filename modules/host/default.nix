{ config, settings, ... }:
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
          ];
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
