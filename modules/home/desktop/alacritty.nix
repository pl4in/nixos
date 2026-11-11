{ lib, ... }: {
  programs.alacritty = {
    enable = true;
    settings = {
      font = {
        normal.family = "FiraCode Nerd Font";
        bold.family = "FiraCode Nerd Font";
        italic.family = "FiraCode Nerd Font";

        size = lib.mkForce 16;
        offset = {
          x = 0;
          y = 0;
        };
      };

      window = {
        dynamic_padding = true;

        padding = {
          x = 0;
          y = 0;
        };
      };

      colors = {
        primary = {
          background = "#1e1e2e";
          bright_foreground = "#b4befe";
          foreground = "#cdd6f4";
        };

        cursor = {
          cursor = "#cdd6f4";
          text = "#1e1e2e";
        };

        normal = {
          black = "#1e1e2e";
          blue = "#89b4fa";
          cyan = "#94e2d5";
          green = "#a6e3a1";
          magenta = "#cba6f7";
          red = "#f38ba8";
          white = "#cdd6f4";
          yellow = "#f9e2af";
        };

        bright = {
          black = "#6c7086";
          blue = "#89b4fa";
          cyan = "#94e2d5";
          green = "#a6e3a1";
          magenta = "#cba6f7";
          red = "#f38ba8";
          white = "#b4befe";
          yellow = "#f9e2af";
        };

        selection = {
          background = "#45475a";
          text = "#cdd6f4";
        };
      };
    };
  };
}
