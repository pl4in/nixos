{
  flake.modules.nixos.niri = { pkgs, ... }: {
    programs.niri = {
      enable = true;
      useNautilus = false;
    };

    # graphical password prompts
    systemd.user.services.polkit-agent = {
      description = "PolicyKit authentication agent";
      wantedBy = [ "niri.service" ];
      after = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };

    # on by default with programs.niri, pulls in ~650 MB of voices
    services.speechd.enable = false;

    environment.systemPackages = with pkgs; [
      xwayland-satellite
      wl-clipboard
    ];
  };

  flake.modules.homeManager.niri =
    {
      config,
      lib,
      pkgs,
      palette,
      ...
    }:
    let
      p = palette;
    in
    {
      wayland.windowManager.niri = {
        enable = true;

        # the package, its systemd units, the portal and xwayland-satellite are
        # set up by the nixos half of this file; the package here validates the config
        systemd.enable = false;
        portalPackage = null;
        xwaylandSatellitePackage = null;

        settings = {
          input = {
            keyboard = {
              xkb.layout = "us";
              numlock = { };
            };

            touchpad = {
              tap = { };
              natural-scroll = { };
              accel-profile = "flat";
              scroll-method = "two-finger";
              middle-emulation = { };
            };

            mouse.accel-profile = "flat";

            # focus-follows-mouse = { };
          };

          output = {
            _args = [ "eDP-1" ];
            mode = "1920x1080";
            scale = 1.0;
          };

          environment = {
            ELECTRON_OZONE_PLATFORM_HINT = "auto";
            QT_QPA_PLATFORM = "wayland;xcb";
            NIXOS_OZONE_WL = "1";
          };

          layout = {
            gaps = p.gap;
            center-focused-column = "never";

            preset-column-widths._children = [
              { proportion = 0.25; }
              { proportion = 0.50; }
              { proportion = 0.75; }
            ];

            default-column-width.proportion = 0.75;

            focus-ring = {
              width = 2;
              active-color = p.accent;
              inactive-color = p.surface0;
              urgent-color = p.red;
            };

            border.off = { };

            shadow = {
              on = { };
              softness = 30;
              spread = 2;
              offset._props = {
                x = 0;
                y = 6;
              };
              color = p.alpha p.crust 0.6;
              inactive-color = p.alpha p.crust 0.35;
            };

            tab-indicator = {
              hide-when-single-tab = { };
              place-within-column = { };
              width = 4;
              gap = 6;
              corner-radius = 4;
              active-color = p.accent;
              inactive-color = p.surface1;
              urgent-color = p.red;
            };

            insert-hint.color = p.alpha p.accent 0.35;

            background-color = "transparent";
          };

          spawn-at-startup = [
            "sh"
            "-c"
            "rfkill block bluetooth"
          ];

          # frosted surfaces only ever blur the wallpaper (xray), which is cheap
          blur = {
            passes = 3;
            offset = 4;
            noise = 0.03;
            saturation = 1.2;
          };

          prefer-no-csd = { };

          hotkey-overlay.skip-at-startup = { };

          # shown behind workspaces in the overview until the blurred
          # wallpaper from wpaperd.nix is up
          overview.backdrop-color = p.crust;

          screenshot-path = null;

          # underdamped springs settle with a small overshoot instead of stopping
          # dead; resize is gentler since its contents are being stretched
          animations =
            let
              spring = damping-ratio: stiffness: {
                spring._props = {
                  inherit damping-ratio stiffness;
                  epsilon = 0.0001;
                };
              };
            in
            {
              workspace-switch = spring 0.72 600;
              horizontal-view-movement = spring 0.78 600;
              window-movement = spring 0.72 650;
              # maximize, fullscreen and preset widths: cross-fade the old and
              # new contents, with the accent rim from window-open glowing at the
              # midpoint of the resize
              window-resize = spring 0.82 700 // {
                custom-shader = ''
                  vec4 resize_color(vec3 coords_curr_geo, vec3 size_curr_geo) {
                      vec3 c = coords_curr_geo;
                      if (c.x < 0.0 || c.x > 1.0 || c.y < 0.0 || c.y > 1.0)
                          return vec4(0.0);

                      float p = niri_clamped_progress;
                      vec4 prev = texture2D(niri_tex_prev, (niri_geo_to_tex_prev * c).st);
                      vec4 next = texture2D(niri_tex_next, (niri_geo_to_tex_next * c).st);
                      vec4 color = mix(prev, next, smoothstep(0.0, 0.7, p));

                      vec2 px = min(c.xy, 1.0 - c.xy) * size_curr_geo.xy;
                      float edge = 1.0 - smoothstep(0.0, 14.0, min(px.x, px.y));
                      float glow = edge * sin(3.14159 * p) * 0.6;
                      color.rgb = mix(color.rgb, ${p.glsl p.accent} * color.a, glow);

                      return color;
                  }
                '';
              };
              overview-open-close = spring 0.75 550;

              # materialise: lift into place from smaller, with a soft
              # accent rim that fades as the window settles
              window-open = {
                duration-ms = 320;
                curve._args = [
                  "cubic-bezier"
                  0.22
                  1.0
                  0.36
                  1.0
                ];
                custom-shader = ''
                  vec4 open_color(vec3 coords_geo, vec3 size_geo) {
                      float p = niri_clamped_progress;

                      // scale up from 88% and rise 40px into place
                      float scale = mix(0.88, 1.0, p);
                      vec2 lift = vec2(0.0, (1.0 - p) * 40.0 / size_geo.y);
                      vec2 uv = (coords_geo.xy - vec2(0.5) - lift) / scale + vec2(0.5);
                      if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
                          return vec4(0.0);

                      vec3 coords_tex = niri_geo_to_tex * vec3(uv, 1.0);
                      vec4 color = texture2D(niri_tex, coords_tex.st);

                      // accent rim: brightest at the edge, gone by the end
                      vec2 px = min(uv, 1.0 - uv) * size_geo.xy;
                      float edge = 1.0 - smoothstep(0.0, 18.0, min(px.x, px.y));
                      float glow = edge * (1.0 - p) * 0.85;
                      color.rgb = mix(color.rgb, ${p.glsl p.accent} * color.a, glow);

                      return color * smoothstep(0.0, 0.4, p);
                  }
                '';
              };

              # sink away: drop 30px and shrink as it fades, quicker than
              # opening so closing never feels sluggish
              window-close = {
                duration-ms = 220;
                curve = "ease-out-quad";
                custom-shader = ''
                  vec4 close_color(vec3 coords_geo, vec3 size_geo) {
                      float p = niri_clamped_progress;

                      float scale = mix(1.0, 0.9, p);
                      vec2 drop = vec2(0.0, p * 30.0 / size_geo.y);
                      vec2 uv = (coords_geo.xy - vec2(0.5) - drop) / scale + vec2(0.5);
                      if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
                          return vec4(0.0);

                      vec3 coords_tex = niri_geo_to_tex * vec3(uv, 1.0);
                      vec4 color = texture2D(niri_tex, coords_tex.st);

                      return color * (1.0 - p);
                  }
                '';
              };
            };

          gestures.hot-corners.off = { };

          # repeated KDL nodes (several workspaces) can't be attrset keys
          _children = [
            { workspace._args = [ "terminal" ]; }
            { workspace._args = [ "browser" ]; }

            {
              window-rule = {
                match._props.app-id = "librewolf";
                open-on-workspace = "browser";
              };
            }

            {
              window-rule = {
                match._props.app-id = "Alacritty";
                open-on-workspace = "terminal";
                background-effect.blur = true;
              };
            }

            {
              layer-rule = {
                match._props.namespace = "^bar$";
                background-effect.blur = true;
                geometry-corner-radius = p.radius * 1.0;
                shadow.on = { };
              };
            }

            {
              layer-rule = {
                # the quickshell launcher: true blur of whatever is behind it
                # (not xray, which would only show the wallpaper)
                match._props.namespace = "^launcher$";
                background-effect = {
                  blur = true;
                  xray = false;
                };
                # the launcher is a 480px disc
                geometry-corner-radius = 240.0;
                shadow.on = { };
              };
            }

            {
              window-rule = {
                geometry-corner-radius = p.radius * 1.0;
                clip-to-geometry = true;
                open-maximized = false;
                # keep the focus ring from bleeding through translucent windows
                draw-border-with-background = false;
              };
            }

            {
              layer-rule = {
                match._props.namespace = "^wallpaper$";
                place-within-backdrop = true;
              };
            }
          ];

          binds =
            let
              wpctl = lib.getExe' pkgs.wireplumber "wpctl";
              brightnessctl = lib.getExe pkgs.brightnessctl;
              quickshell = lib.getExe config.programs.quickshell.package;
            in
            {
              "Mod+Shift+Slash".show-hotkey-overlay = { };
              # a window from the daemon in alacritty.nix skips process and GPU setup
              "Mod+T".spawn-sh = "alacritty msg create-window || alacritty";
              # the launcher watches this file (quickshell/launcher/shell.qml)
              "Mod+D".spawn-sh =
                "${lib.getExe' pkgs.coreutils "touch"} \"$XDG_RUNTIME_DIR\"/quickshell-launcher-toggle";
              # the bar's notifications (quickshell/bar/Notifications.qml)
              "Mod+N".spawn-sh = "${quickshell} ipc -c bar call notifications go";
              "Mod+Shift+N".spawn-sh = "${quickshell} ipc -c bar call notifications hush";
              "XF86AudioRaiseVolume" = {
                _props.allow-when-locked = true;
                spawn-sh = "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.5";
              };
              "XF86AudioLowerVolume" = {
                _props.allow-when-locked = true;
                spawn-sh = "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1- -l 1.5";
              };
              "XF86AudioMute" = {
                _props.allow-when-locked = true;
                spawn-sh = "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle";
              };
              "XF86AudioMicMute" = {
                _props.allow-when-locked = true;
                spawn-sh = "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
              };
              "XF86MonBrightnessUp" = {
                _props.allow-when-locked = true;
                spawn-sh = "${brightnessctl} --class=backlight set +5%";
              };
              "XF86MonBrightnessDown" = {
                _props.allow-when-locked = true;
                spawn-sh = "${brightnessctl} --class=backlight set 5%-";
              };
              "Mod+Space" = {
                _props.repeat = false;
                toggle-overview = { };
              };
              "Mod+Q" = {
                _props.repeat = false;
                close-window = { };
              };
              "Mod+Left".focus-column-left = { };
              "Mod+Right".focus-column-right = { };
              "Mod+Shift+Left".move-column-left = { };
              "Mod+Shift+Right".move-column-right = { };
              "Mod+Shift+Up".move-window-up = { };
              "Mod+Shift+Down".move-window-down = { };
              "Mod+Home".focus-column-first = { };
              "Mod+End".focus-column-last = { };
              "Mod+Shift+Home".move-column-to-first = { };
              "Mod+Shift+End".move-column-to-last = { };
              "Mod+Up".focus-workspace-up = { };
              "Mod+Down".focus-workspace-down = { };
              "Mod+Ctrl+Shift+Up".move-column-to-workspace-up = { };
              "Mod+Ctrl+Shift+Down".move-column-to-workspace-down = { };
              "Mod+Shift+Page_Down".move-workspace-down = { };
              "Mod+Shift+Page_Up".move-workspace-up = { };
              "Mod+Shift+U".move-workspace-down = { };
              "Mod+Shift+I".move-workspace-up = { };
              "Mod+Alt+Left".focus-monitor-left = { };
              "Mod+Alt+Right".focus-monitor-right = { };
              "Mod+Alt+Up".focus-monitor-up = { };
              "Mod+Alt+Down".focus-monitor-down = { };
              "Mod+Alt+Shift+Left".move-column-to-monitor-left = { };
              "Mod+Alt+Shift+Right".move-column-to-monitor-right = { };
              "Mod+Alt+Shift+Up".move-column-to-monitor-up = { };
              "Mod+Alt+Shift+Down".move-column-to-monitor-down = { };
              "Mod+1".focus-workspace = 1;
              "Mod+2".focus-workspace = 2;
              "Mod+3".focus-workspace = 3;
              "Mod+4".focus-workspace = 4;
              "Mod+5".focus-workspace = 5;
              "Mod+6".focus-workspace = 6;
              "Mod+7".focus-workspace = 7;
              "Mod+8".focus-workspace = 8;
              "Mod+9".focus-workspace = 9;
              "Mod+Shift+1".move-column-to-workspace = 1;
              "Mod+Shift+2".move-column-to-workspace = 2;
              "Mod+Shift+3".move-column-to-workspace = 3;
              "Mod+Shift+4".move-column-to-workspace = 4;
              "Mod+Shift+5".move-column-to-workspace = 5;
              "Mod+Shift+6".move-column-to-workspace = 6;
              "Mod+Shift+7".move-column-to-workspace = 7;
              "Mod+Shift+8".move-column-to-workspace = 8;
              "Mod+Shift+9".move-column-to-workspace = 9;
              "Mod+BracketLeft".consume-or-expel-window-left = { };
              "Mod+BracketRight".consume-or-expel-window-right = { };
              "Mod+Comma".consume-window-into-column = { };
              "Mod+Period".expel-window-from-column = { };
              "Mod+R".switch-preset-column-width = { };
              "Mod+Shift+R".switch-preset-window-height = { };
              "Mod+Ctrl+R".reset-window-height = { };
              "Mod+F".maximize-column = { };
              "Mod+Shift+F".fullscreen-window = { };
              "Mod+Ctrl+F".expand-column-to-available-width = { };
              "Mod+C".center-column = { };
              "Mod+Ctrl+C".center-visible-columns = { };
              "Mod+Minus".set-column-width = "-10%";
              "Mod+Equal".set-column-width = "+10%";
              "Mod+Shift+Minus".set-window-height = "-10%";
              "Mod+Shift+Equal".set-window-height = "+10%";
              "Mod+V".toggle-window-floating = { };
              "Mod+Shift+V".switch-focus-between-floating-and-tiling = { };
              "Mod+W".toggle-column-tabbed-display = { };
              "Mod+Shift+W".spawn = [
                (lib.getExe' config.services.wpaperd.package "wpaperctl")
                "next-wallpaper"
              ];
              "Print".screenshot = { };
              "Ctrl+Print".screenshot-screen = { };
              "Alt+Print".screenshot-window = { };
              "Mod+Escape" = {
                _props.allow-inhibiting = false;
                toggle-keyboard-shortcuts-inhibit = { };
              };
              "Mod+Shift+E".quit = { };
              "Ctrl+Alt+Delete".quit = { };
            };
        };
      };
    };
}
