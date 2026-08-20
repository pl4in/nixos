{ ... }: {
  imports = [
    ./core.nix
    ./boot.nix
    ./audio.nix
    ./network.nix
    ./fonts.nix
    ./users.nix
    ./stylix.nix
    ./niri.nix
    ./power.nix
    ./substituters.nix
    ./zsh.nix
    ./virtualization.nix
  ];
}
