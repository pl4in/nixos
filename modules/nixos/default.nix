{ ... }: {
  imports = [
    ./core.nix
    ./boot.nix
    ./audio.nix
    ./network.nix
    ./sops.nix
    ./wifi.nix
    ./fonts.nix
    ./users.nix
    ./niri.nix
    ./power.nix
    ./zsh.nix
    ./virtualization.nix
    ./programs.nix
    ./nix-ld.nix
    ./btop.nix
  ];
}
