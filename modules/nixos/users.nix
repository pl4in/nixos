{ pkgs, vars, ... }: {
  programs.zsh.enable = true;

  users.users.${vars.user.username} = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.zsh;
  };
}
