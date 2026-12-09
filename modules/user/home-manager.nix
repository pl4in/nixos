{ inputs, config, ... }:
let
  inherit (config.my) user;
in
{
  # home-manager as a NixOS module; which home modules a user gets is decided
  # by the host (see hosts/cypher)
  flake.modules.nixos.home-manager = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "bak";
    };
  };

  # the basics every home needs
  flake.modules.homeManager.home-manager = {
    programs.home-manager.enable = true;

    home.username = "${user.username}";
    home.homeDirectory = "/home/${user.username}";

    home.stateVersion = "26.11";
  };
}
