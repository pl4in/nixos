{
  flake.modules.homeManager.palette =
    { lib, ... }:
    let
      # Catppuccin Mocha
      mocha = {
        rosewater = "#f5e0dc";
        flamingo = "#f2cdcd";
        pink = "#f5c2e7";
        mauve = "#cba6f7";
        red = "#f38ba8";
        maroon = "#eba0ac";
        peach = "#fab387";
        yellow = "#f9e2af";
        green = "#a6e3a1";
        teal = "#94e2d5";
        sky = "#89dceb";
        sapphire = "#74c7ec";
        blue = "#89b4fa";
        lavender = "#b4befe";
        text = "#cdd6f4";
        subtext1 = "#bac2de";
        subtext0 = "#a6adc8";
        overlay2 = "#9399b2";
        overlay1 = "#7f849c";
        overlay0 = "#6c7086";
        surface2 = "#585b70";
        surface1 = "#45475a";
        surface0 = "#313244";
        base = "#1e1e2e";
        mantle = "#181825";
        crust = "#11111b";
      };

      # The one colour that means "focused / active / selected" everywhere:
      # niri's focus ring, the bar, the launcher, the lockscreen, GTK and Kvantum.
      # Any Catppuccin accent name works.
      accentName = "lavender";
    in
    {
      _module.args.palette = mocha // {
        inherit accentName;
        accent = mocha.${accentName};

        # shared shape language
        radius = 12;
        gap = 12;

        # one type family everywhere: Geist for UI text, Geist Mono (with Nerd Font
        # icons) for the terminal and labels, Geist Serif for serif text. The
        # system-wide fontconfig defaults in modules/desktop/fonts.nix name the same.
        fonts = {
          sans = "Geist";
          serif = "Geist Serif";
          mono = "GeistMono Nerd Font";
        };

        # glsl "#b4befe" -> "vec3(0.705882, 0.745098, 0.996078)", for niri shaders
        glsl =
          color:
          let
            channel = i: toString (lib.fromHexString (builtins.substring i 2 color) / 255.0);
          in
          "vec3(${channel 1}, ${channel 3}, ${channel 5})";

        # alpha "#rrggbb" 0.5 -> "#rrggbb80"
        alpha =
          color: a:
          color + lib.toLower (lib.fixedWidthString 2 "0" (lib.toHexString (builtins.floor (a * 255 + 0.5))));
      };
    };
}
