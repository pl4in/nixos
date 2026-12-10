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

      # sudo's "lectured" marker in /var/db/sudo goes with the root wipe
      security.sudo.extraConfig = "Defaults lecture = never";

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
