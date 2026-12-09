{ config, ... }:
let
  inherit (config.my) user;
in
{
  flake.modules.nixos.account =
    {
      pkgs,
      config,
      ...
    }:
    {
      sops.secrets.user-password.neededForUsers = true;

      users = {
        mutableUsers = false;
        users.root.hashedPassword = "!";

        users.${user.username} = {
          isNormalUser = true;
          shell = pkgs.zsh;
          hashedPasswordFile = config.sops.secrets.user-password.path;

          extraGroups = [
            "wheel"
            "networkmanager"
            "pipewire" # raises the realtime limits PipeWire uses
          ];
        };
      };
    };
}
