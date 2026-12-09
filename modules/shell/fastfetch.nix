{
  flake.modules.homeManager.fastfetch =
    { palette, ... }:
    let
      p = palette;
    in
    {
      programs.fastfetch = {
        enable = true;
        settings = {
          logo = {
            source = "nixos_small";
            # the logo is drawn with six colour slots; alternate the accent
            # with a muted grey so it reads as one two-tone mark
            color = {
              "1" = p.accent;
              "2" = p.overlay0;
              "3" = p.accent;
              "4" = p.overlay0;
              "5" = p.accent;
              "6" = p.overlay0;
            };
            padding.right = 2;
          };

          display = {
            separator = "  ";
            color = {
              keys = p.accent;
              output = p.subtext1;
            };
          };

          modules = [
            {
              type = "title";
              color = {
                user = p.accent;
                at = p.overlay0;
                host = p.text;
              };
            }
            {
              type = "os";
              key = "os    ";
            }
            {
              type = "kernel";
              key = "kernel";
            }
            {
              type = "packages";
              key = "pkgs  ";
            }
            {
              type = "uptime";
              format = "{?days}{days}d {?}{hours}h {minutes}m";
              key = "uptime";
            }
            {
              type = "memory";
              key = "memory";
            }
            {
              type = "disk";
              folders = "/";
              key = "disk  ";
            }
          ];
        };
      };
    };
}
