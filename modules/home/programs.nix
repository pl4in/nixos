{ pkgs, ... }: {
  home.packages = with pkgs; [
    file
    (p7zip.override { enableUnfree = true; })
    libreoffice
    android-tools
    umu-launcher
    (discord.override { withVencord = true; })
    brave-origin
  ];

  programs.librewolf.enable = true;
}
