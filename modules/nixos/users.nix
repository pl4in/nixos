{
  pkgs,
  vars,
  config,
  ...
}:
{
  sops.secrets.user-password.neededForUsers = true;

  users = {
    mutableUsers = false;
    users.root.hashedPassword = "!";

    users.${vars.user.username} = {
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
}
