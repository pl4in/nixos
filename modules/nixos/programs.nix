{ pkgs, vars, ... }: {
  environment.systemPackages = with pkgs; [
    vim
    git
  ];

  programs.gamescope.enable = true;

  # nh wraps nixos-rebuild with a build progress view and a package diff;
  # cleaning stays with nix.gc, since nh clean drops direnv gcroots by default
  programs.nh = {
    enable = true;
    flake = "/home/${vars.user.username}/nixos";
  };
}
