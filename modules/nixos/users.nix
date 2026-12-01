{ pkgs, vars, ... }: {
  users.users.${vars.user.username} = {
    isNormalUser = true;
    shell = pkgs.zsh;

    extraGroups = [
      "wheel"
      "networkmanager"
      "pipewire" # raises the realtime limits PipeWire uses
    ];
  };
}
