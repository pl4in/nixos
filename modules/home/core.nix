{ vars, ... }: {
  programs.home-manager.enable = true;

  home.username = "${vars.user.username}";
  home.homeDirectory = "/home/${vars.user.username}";

  home.stateVersion = "26.11";
}
