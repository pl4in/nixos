{ pkgs, ... }: {
  home.packages = with pkgs; [
    p7zip
    librewolf
    libreoffice
  ];

  programs.btop = {
    enable = true;
    settings = {
      "update_ms" = 100;
    };
  };
}
