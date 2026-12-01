{ lib, pkgs, ... }: {
  wayland.windowManager.niri = {
    enable = true;

    # the package, its systemd units, the portal and xwayland-satellite are
    # set up in modules/nixos/niri.nix; the package here validates the config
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
        gaps = 10;
        center-focused-column = "never";

        preset-column-widths._children = [
          { proportion = 0.25; }
          { proportion = 0.50; }
          { proportion = 0.75; }
        ];

        default-column-width.proportion = 0.75;

        focus-ring = {
          width = 1.5;
          # active-color = "#89dceb";
          # inactive-color = "#505050";
        };

        border.off = { };

        background-color = "transparent";
      };

      spawn-at-startup = [
        "sh"
        "-c"
        "rfkill block bluetooth"
      ];

      prefer-no-csd = { };

      hotkey-overlay.skip-at-startup = { };

      screenshot-path = null;

      animations.slowdown = 1.0;

      gestures.hot-corners.off = { };

      # nodes that repeat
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
          };
        }

        {
          window-rule = {
            geometry-corner-radius = 5.0;
            clip-to-geometry = true;
            open-maximized = false;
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
        in
        {
          "Mod+Shift+Slash".show-hotkey-overlay = { };
          "Mod+T".spawn = [ "alacritty" ];
          "Mod+D".spawn = [
            "rofi"
            "-show"
            "drun"
          ];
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
}
