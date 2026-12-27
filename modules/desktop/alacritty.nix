{
  flake.modules.homeManager.alacritty =
    {
      config,
      lib,
      palette,
      ...
    }:
    let
      p = palette;
    in
    {
      # windows opened with `alacritty msg create-window` share this process;
      # a crash takes all of them down
      systemd.user.services.alacritty-daemon = {
        Unit = {
          Description = "Alacritty daemon";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
          # a restart closes every window, killing a switch run from one of them
          # before it sets the system profile and boot entry
          X-SwitchMethod = "keep-old";
        };
        Service = {
          ExecStart = "${lib.getExe config.programs.alacritty.package} --daemon";
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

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
