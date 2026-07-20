{ pkgs, ... }: {
  home.pointerCursor.enable = true;

  stylix = {
    targets = {
      waybar.enable = false;
      rofi.enable = false;
      gtk.enable = false;
      nixvim.enable = false;
      neovim.enable = false;
    };
  };

  gtk = {
    enable = true;
    theme = {
      package = pkgs.catppuccin-gtk.override { variant = "mocha"; };
      name = "catppuccin-mocha-blue-standard";
    };
  };
}
