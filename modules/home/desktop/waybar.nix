{ ... }: {
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";

        output = [
          "eDP-1"
        ];

        modules-left = [
          "clock"
          "niri/workspaces"
        ];

        modules-right = [
          "pulseaudio"
          "network"
          "battery"
        ];

        clock = {
          format = "{:%d %b · %H:%M}";
          timezone = "Asia/Kolkata";
          tooltip = false;
        };

        "niri/workspaces" = {
          format = "{index}";
        };

        pulseaudio = {
          format = "{icon} {volume}%";
          format-icons = {
            default = [
              ""
              ""
              " "
            ];
          };
          format-muted = " Muted";
          tooltip = false;
        };

        network = {
          format-disconnected = "";
          format-wifi = "  {essid}";
          tooltip = false;
        };

        battery = {
          format = "{icon} {capacity}%";
          format-charging = " {capacity}%";
          format-icons = [
            ""
            ""
            ""
            ""
            ""
          ];
          states = {
            critical = 15;
            warning = 30;
          };
          tooltip = false;
        };
      };
    };

    style = ''
      	@define-color mauve #cba6f7;
      	@define-color peach #fab387;
      	@define-color yellow #f9e2af;
      	@define-color green #a6e3a1;
      	@define-color blue #89b4fa;
      	@define-color lavender #b4befe;
      	@define-color text #cdd6f4;
      	@define-color base #1e1e2e;
      	@define-color mantle #181825;
      	@define-color crust #11111b;

      	* {
      	  border: none;

      	  font-family: 'FiraCode Nerd Font';
      	  font-size: 18px;
      	  font-weight: 700;

      	  /* min-height: 15px; */
      	  margin-top: 5px;
      	}

      	window#waybar {
      	  background-color: transparent;
      	}

      	#workspaces {
      	  padding: 5px 6px;
      	  margin: 0 0 0 12px;
      	  border-radius: 46px;

      	  color: @text;
      	  background-color: @base;
      	}

      	/* same vertical padding in every state, or each switch resizes the bar */
      	#workspaces button {
      	  padding: 0px 6px 3px;
      	  margin: 0px 6px;
      	  border-radius: 46px;

      	  color: transparent;
      	  background-color: @mantle;
      	  transition: all 0.3s ease-in-out;
      	}

      	/* waybar >= 0.16 wraps the label in a box packed to the start, so
      	   size the label (which centres its text) instead of the button,
      	   and stop the global margin-top from stacking on the box. */
      	#workspaces button box {
      	  margin-top: 0;
      	}

      	/* 32px matches the GTK theme's text-button width, which the buttons
      	   no longer get. The width needs its own transition to keep pace with
      	   the button's colour fade. */
      	#workspaces button label {
      	  min-width: 32px;
      	  transition: min-width 0.3s ease-in-out;
      	}

      	#workspaces button.active label,
      	#workspaces button:hover label {
      	  min-width: 50px;
      	}

      	#workspaces button.active {
      	  font-size: 13px;

      	  color: @crust;
      	  background-color: @blue;
      	  transition: all 0.3s ease-in-out;
      	}

      	#workspaces button:hover {
      	  border-radius: 16px;
      	  background-size: 400% 400%;

      	  background-color: @lavender;
      	  color: @crust;
      	}

      	#clock,
      	#pulseaudio,
      	#network,
      	#battery {
      	  background-color: @base;
      	  padding: 0 15px 0 15px;
      	  margin: 0 0 0 12px;
      	  border-radius: 50px;
      	  /* border: 1px solid @mantle; */
      	}

      	#clock {
      	  padding-top: 3px;
      	  color: @peach;
      	}

      	#pulseaudio {
      	  color: @yellow;
      	}

      	#network {
      	  color: @mauve;
      	}

      	#battery {
      	  color: @green;
      	  margin-right: 12px;
      	}
    '';
  };
}
