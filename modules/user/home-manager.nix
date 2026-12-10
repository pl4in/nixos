{ inputs, config, ... }:
let
  inherit (config.my) user;
in
{
  # which home modules a user gets is decided by the host
  flake.modules.nixos.home-manager = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "bak";
    };
  };

  flake.modules.homeManager.home-manager = {
    programs.home-manager.enable = true;

    home.username = "${user.username}";
    home.homeDirectory = "/home/${user.username}";

    home.stateVersion = "26.11";
  };
}
