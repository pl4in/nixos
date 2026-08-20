{ ... }: {
  imports = [
    ./git.nix
    ./desktop
    ./neovim
    ./core.nix
    ./programs.nix
    ./stylix.nix
    ./zsh.nix
    ./fastfetch.nix
    ./direnv.nix
    ./nix-index.nix
    ./btop.nix
  ];
}
