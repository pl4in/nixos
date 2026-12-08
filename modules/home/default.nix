{ ... }: {
  imports = [
    ./palette.nix
    ./git.nix
    ./desktop
    ./neovim
    ./core.nix
    ./programs.nix
    ./theme.nix
    ./zsh.nix
    ./fastfetch.nix
    ./direnv.nix
    ./nix-index.nix
    ./btop.nix
  ];
}
