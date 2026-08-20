{ pkgs, ... }: {
  home.packages = with pkgs; [
    file
    (p7zip.override { enableUnfree = true; })
    libreoffice
    android-tools
    umu-launcher
    wineWow64Packages.stagingFull
  ];

  programs.librewolf.enable = true;
}
