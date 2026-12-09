{ config, ... }:
let
  inherit (config.my) user;
in
{
  # git for root and every user; the per-user config is home-manager's
  flake.modules.nixos.git =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.git ];
    };

  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      settings = {
        user = {
          name = user.fullname;
          email = user.email;
        };
        init.defaultBranch = "main";
      };
    };

    programs.gh = {
      enable = true;
      gitCredentialHelper.enable = false;
      settings = {
        git_protocol = "ssh";
        aliases.co = "pr checkout";
      };
    };
  };
}
