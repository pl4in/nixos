{
  flake.modules.homeManager.alacritty =
    { lib, palette, ... }:
    let
      p = palette;
    in
    {
      programs.alacritty = {
        enable = true;
        settings = {
          font = {
            normal.family = p.fonts.mono;
            bold.family = p.fonts.mono;
            italic.family = p.fonts.mono;

            size = lib.mkForce 15;
            offset = {
              x = 0;
              y = 0;
            };
          };

          window = {
            dynamic_padding = true;

            padding = {
              x = 16;
              y = 12;
            };

            # niri blurs the wallpaper behind it (see niri.nix)
            opacity = 0.88;
          };

          colors = {
            primary = {
              background = p.base;
              foreground = p.text;
              bright_foreground = p.lavender;
            };

            cursor = {
              cursor = p.rosewater;
              text = p.base;
            };

            normal = {
              black = p.surface1;
              red = p.red;
              green = p.green;
              yellow = p.yellow;
              blue = p.blue;
              magenta = p.mauve;
              cyan = p.teal;
              white = p.subtext1;
            };

            bright = {
              black = p.surface2;
              red = p.red;
              green = p.green;
              yellow = p.yellow;
              blue = p.blue;
              magenta = p.mauve;
              cyan = p.teal;
              white = p.subtext0;
            };

            selection = {
              background = p.surface2;
              text = p.text;
            };
          };
        };
      };
    };
}
