{ pkgs, ... }: {
  home.packages = with pkgs; [
    file
    p7zip
    librewolf
    libreoffice
    android-tools
    umu-launcher
  ];

  programs.btop = {
    enable = true;
    settings = {
      "update_ms" = 100;
    };
  };
}
