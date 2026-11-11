{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    vim
    git
  ];

  programs.gamescope.enable = true;
}
