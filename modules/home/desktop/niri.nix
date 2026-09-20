{ lib, pkgs, ... }: {
  programs.niri = {
    settings = {
      input = {
        keyboard = {
          xkb.layout = "us";
          numlock = true;
        };

        touchpad = {
          tap = true;
          natural-scroll = true;
          accel-profile = "flat";
          scroll-method = "two-finger";
          middle-emulation = true;
        };

        mouse.accel-profile = "flat";

        # focus-follows-mouse = true;
      };

      outputs."eDP-1" = {
        mode = {
          width = 1920;
          height = 1080;
        };
        scale = 1.0;
      };

      environment = {
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
        QT_QPA_PLATFORM = "wayland";
        NIXOS_OZONE_WL = "1";
        GTK_THEME = "catppuccin-mocha-blue-standard";
      };

      layout = {
        gaps = 10;
        center-focused-column = "never";

        preset-column-widths = [
          { proportion = 0.25; }
          { proportion = 0.50; }
          { proportion = 0.75; }
        ];

        default-column-width.proportion = 0.75;

        focus-ring = {
          enable = true;
          width = 1.5;
          # active.color = "#89dceb";
          # inactive.color = "#505050";
        };

        border.enable = false;

        background-color = "transparent";
      };

      spawn-at-startup = [
        {
          argv = [
            "sh"
            "-c"
            "rfkill block bluetooth"
          ];
        }
      ];

      prefer-no-csd = true;

      hotkey-overlay.skip-at-startup = true;

      screenshot-path = null;

      animations.slowdown = 1;

      workspaces = {
        "01" = {
          name = "terminal";
        };
        "02" = {
          name = "browser";
        };
      };

      window-rules = [
        {
          matches = [
            {
              app-id = "librewolf";
            }
          ];
          open-on-workspace = "browser";
        }

        {
          matches = [
            {
              app-id = "Alacritty";
            }
          ];
          open-on-workspace = "terminal";
        }

        {
          geometry-corner-radius = {
            top-left = 5.0;
            top-right = 5.0;
            bottom-left = 5.0;
            bottom-right = 5.0;
          };
          clip-to-geometry = true;
          open-maximized = false;
        }
      ];

      layer-rules = [
        {
          matches = [
            {
              namespace = "^wallpaper$";
            }
          ];
          place-within-backdrop = true;
        }
      ];

      gestures.hot-corners.enable = false;

      binds =
        let
          wpctl = lib.getExe' pkgs.wireplumber "wpctl";
          brightnessctl = lib.getExe pkgs.brightnessctl;
        in
        {

          "Mod+Shift+Slash" = {
            action.show-hotkey-overlay = { };
          };

          "Mod+T" = {
            action.spawn = [ "alacritty" ];
          };

          "Mod+D" = {
            action.spawn = [
              "rofi"
              "-show"
              "drun"
            ];
          };

          "XF86AudioRaiseVolume" = {
            allow-when-locked = true;
            action.spawn-sh = "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.5";
          };

          "XF86AudioLowerVolume" = {
            allow-when-locked = true;
            action.spawn-sh = "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1- -l 1.5";
          };

          "XF86AudioMute" = {
            allow-when-locked = true;
            action.spawn-sh = "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle";
          };

          "XF86AudioMicMute" = {
            allow-when-locked = true;
            action.spawn-sh = "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          };

          "XF86MonBrightnessUp" = {
            allow-when-locked = true;
            action.spawn-sh = "${brightnessctl} --class=backlight set +5%";
          };

          "XF86MonBrightnessDown" = {
            allow-when-locked = true;
            action.spawn-sh = "${brightnessctl} --class=backlight set 5%-";
          };

          "Mod+Space" = {
            repeat = false;
            action.toggle-overview = { };
          };

          "Mod+Q" = {
            repeat = false;
            action.close-window = { };
          };

          "Mod+Left" = {
            action.focus-column-left = { };
          };

          "Mod+Right" = {
            action.focus-column-right = { };
          };

          "Mod+Shift+Left" = {
            action.move-column-left = { };
          };

          "Mod+Shift+Right" = {
            action.move-column-right = { };
          };

          "Mod+Shift+Up" = {
            action.move-window-up = { };
          };

          "Mod+Shift+Down" = {
            action.move-window-down = { };
          };

          "Mod+Home" = {
            action.focus-column-first = { };
          };

          "Mod+End" = {
            action.focus-column-last = { };
          };

          "Mod+Shift+Home" = {
            action.move-column-to-first = { };
          };

          "Mod+Shift+End" = {
            action.move-column-to-last = { };
          };

          "Mod+Up" = {
            action.focus-workspace-up = { };
          };

          "Mod+Down" = {
            action.focus-workspace-down = { };
          };

          "Mod+Ctrl+Shift+Up" = {
            action.move-column-to-workspace-up = { };
          };

          "Mod+Ctrl+Shift+Down" = {
            action.move-column-to-workspace-down = { };
          };

          "Mod+Shift+Page_Down" = {
            action.move-workspace-down = { };
          };

          "Mod+Shift+Page_Up" = {
            action.move-workspace-up = { };
          };

          "Mod+Shift+U" = {
            action.move-workspace-down = { };
          };

          "Mod+Shift+I" = {
            action.move-workspace-up = { };
          };

          "Mod+Alt+Left" = {
            action.focus-monitor-left = { };
          };

          "Mod+Alt+Right" = {
            action.focus-monitor-right = { };
          };

          "Mod+Alt+Up" = {
            action.focus-monitor-up = { };
          };

          "Mod+Alt+Down" = {
            action.focus-monitor-down = { };
          };

          "Mod+Alt+Shift+Left" = {
            action.move-column-to-monitor-left = { };
          };

          "Mod+Alt+Shift+Right" = {
            action.move-column-to-monitor-right = { };
          };

          "Mod+Alt+Shift+Up" = {
            action.move-column-to-monitor-up = { };
          };

          "Mod+Alt+Shift+Down" = {
            action.move-column-to-monitor-down = { };
          };
          "Mod+1" = {
            action.focus-workspace = 1;
          };
          "Mod+2" = {
            action.focus-workspace = 2;
          };
          "Mod+3" = {
            action.focus-workspace = 3;
          };
          "Mod+4" = {
            action.focus-workspace = 4;
          };
          "Mod+5" = {
            action.focus-workspace = 5;
          };
          "Mod+6" = {
            action.focus-workspace = 6;
          };
          "Mod+7" = {
            action.focus-workspace = 7;
          };
          "Mod+8" = {
            action.focus-workspace = 8;
          };
          "Mod+9" = {
            action.focus-workspace = 9;
          };

          "Mod+Shift+1" = {
            action.move-column-to-workspace = 1;
          };
          "Mod+Shift+2" = {
            action.move-column-to-workspace = 2;
          };
          "Mod+Shift+3" = {
            action.move-column-to-workspace = 3;
          };
          "Mod+Shift+4" = {
            action.move-column-to-workspace = 4;
          };
          "Mod+Shift+5" = {
            action.move-column-to-workspace = 5;
          };
          "Mod+Shift+6" = {
            action.move-column-to-workspace = 6;
          };
          "Mod+Shift+7" = {
            action.move-column-to-workspace = 7;
          };
          "Mod+Shift+8" = {
            action.move-column-to-workspace = 8;
          };
          "Mod+Shift+9" = {
            action.move-column-to-workspace = 9;
          };

          "Mod+BracketLeft" = {
            action.consume-or-expel-window-left = { };
          };

          "Mod+BracketRight" = {
            action.consume-or-expel-window-right = { };
          };

          "Mod+Comma" = {
            action.consume-window-into-column = { };
          };

          "Mod+Period" = {
            action.expel-window-from-column = { };
          };

          "Mod+R" = {
            action.switch-preset-column-width = { };
          };

          "Mod+Shift+R" = {
            action.switch-preset-window-height = { };
          };

          "Mod+Ctrl+R" = {
            action.reset-window-height = { };
          };

          "Mod+F" = {
            action.maximize-column = { };
          };

          "Mod+Shift+F" = {
            action.fullscreen-window = { };
          };

          "Mod+Ctrl+F" = {
            action.expand-column-to-available-width = { };
          };

          "Mod+C" = {
            action.center-column = { };
          };

          "Mod+Ctrl+C" = {
            action.center-visible-columns = { };
          };

          "Mod+Minus" = {
            action.set-column-width = "-10%";
          };

          "Mod+Equal" = {
            action.set-column-width = "+10%";
          };

          "Mod+Shift+Minus" = {
            action.set-window-height = "-10%";
          };

          "Mod+Shift+Equal" = {
            action.set-window-height = "+10%";
          };

          "Mod+V" = {
            action.toggle-window-floating = { };
          };

          "Mod+Shift+V" = {
            action.switch-focus-between-floating-and-tiling = { };
          };

          "Mod+W" = {
            action.toggle-column-tabbed-display = { };
          };

          "Print" = {
            action.screenshot = { };
          };

          "Ctrl+Print" = {
            action.screenshot-screen = { };
          };

          "Alt+Print" = {
            action.screenshot-window = { };
          };

          "Mod+Escape" = {
            allow-inhibiting = false;
            action.toggle-keyboard-shortcuts-inhibit = { };
          };

          "Mod+Shift+E" = {
            action.quit = { };
          };

          "Ctrl+Alt+Delete" = {
            action.quit = { };
          };

        };
    };
  };
}
