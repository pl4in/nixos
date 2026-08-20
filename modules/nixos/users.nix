{ pkgs, vars, ... }: {
  users.users.${vars.user.username} = {
    isNormalUser = true;
    shell = pkgs.zsh;

    extraGroups = [
      "wheel"
      "networkmanager"
      "pipewire"
      "podman"
    ];
  };
}
