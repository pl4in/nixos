{ config, ... }: {
  programs.rofi = {
    enable = true;
    modes = [ "drun" ];
    extraConfig = {
      modi = "drun";
      show-icons = true;
      drun-display-format = "{name}";
      window-format = "{w} · {c} · {t}";
    };

    theme =
      let
        inherit (config.lib.formats.rasi) mkLiteral;
      in
      {
        "*" = {
          background = mkLiteral "#181825FF";
          background-alt = mkLiteral "#313244FF";
          foreground = mkLiteral "#CDD6F4FF";
          muted = mkLiteral "#A6ADC8FF";
          divider = mkLiteral "#585B7040";
          selected = mkLiteral "#89B4FAFF";
          selected-soft = mkLiteral "#89B4FA22";
          active = mkLiteral "#A6E3A1FF";
          urgent = mkLiteral "#F38BA8FF";

          border-colour = mkLiteral "var(selected)";
          handle-colour = mkLiteral "var(selected)";
          background-colour = mkLiteral "var(background)";
          foreground-colour = mkLiteral "var(foreground)";
          alternate-background = mkLiteral "var(background-alt)";

          normal-background = mkLiteral "var(background)";
          normal-foreground = mkLiteral "var(foreground)";

          urgent-background = mkLiteral "var(urgent)";
          urgent-foreground = mkLiteral "var(background)";

          active-background = mkLiteral "var(active)";
          active-foreground = mkLiteral "var(background)";

          selected-normal-background = mkLiteral "var(selected-soft)";
          selected-normal-foreground = mkLiteral "var(foreground)";

          selected-urgent-background = mkLiteral "var(active)";
          selected-urgent-foreground = mkLiteral "var(background)";

          selected-active-background = mkLiteral "var(urgent)";
          selected-active-foreground = mkLiteral "var(background)";

          alternate-normal-background = mkLiteral "var(background)";
          alternate-normal-foreground = mkLiteral "var(foreground)";

          alternate-urgent-background = mkLiteral "var(urgent)";
          alternate-urgent-foreground = mkLiteral "var(background)";

          alternate-active-background = mkLiteral "var(active)";
          alternate-active-foreground = mkLiteral "var(background)";
        };

        "#window" = {
          transparency = "real";
          location = mkLiteral "center";
          anchor = mkLiteral "center";
          fullscreen = false;
          width = mkLiteral "800px";
          x-offset = mkLiteral "0px";
          y-offset = mkLiteral "0px";

          enabled = true;
          margin = mkLiteral "0px";
          padding = mkLiteral "0px";
          border = mkLiteral "1px solid";
          border-radius = mkLiteral "16px";
          border-color = mkLiteral "#89b4fa33";
          cursor = "default";
          background-color = mkLiteral "@background-colour";
        };

        "#mainbox" = {
          enabled = true;
          spacing = mkLiteral "0px";
          margin = mkLiteral "0px";
          padding = mkLiteral "0px";
          border = mkLiteral "0px solid";
          background-color = mkLiteral "transparent";
          children = map mkLiteral [
            "inputbar"
            "listview"
            "message"
          ];
        };

        "#inputbar" = {
          enabled = true;
          spacing = mkLiteral "10px";
          margin = mkLiteral "0px";
          padding = mkLiteral "18px 24px";
          border = mkLiteral "0px 0px 1px 0px";
          border-color = mkLiteral "@divider";
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "@foreground-colour";
          children = map mkLiteral [
            "textbox-prompt-colon"
            "entry"
          ];
        };

        "#prompt" = {
          enabled = true;
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#textbox-prompt-colon" = {
          enabled = true;
          expand = false;
          str = "";
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#entry" = {
          enabled = true;
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
          cursor = "text";
          placeholder = "Search for anything...";
          placeholder-color = mkLiteral "@muted";
        };

        "#num-filtered-rows" = {
          enabled = true;
          expand = false;
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#textbox-num-sep" = {
          enabled = true;
          expand = false;
          str = "/";
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#num-rows" = {
          enabled = true;
          expand = false;
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#case-indicator" = {
          enabled = true;
          background-color = mkLiteral "inherit";
          text-color = mkLiteral "inherit";
        };

        "#listview" = {
          enabled = true;
          columns = 1;
          lines = 8;
          cycle = true;
          dynamic = true;
          scrollbar = true;
          layout = mkLiteral "vertical";
          reverse = false;
          fixed-height = true;
          fixed-columns = true;

          spacing = mkLiteral "2px";
          margin = mkLiteral "0px";
          padding = mkLiteral "14px 16px";
          border = mkLiteral "0px solid";
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "@foreground-colour";
          cursor = "default";
        };

        "#scrollbar" = {
          handle-width = mkLiteral "0px";
          handle-color = mkLiteral "@handle-colour";
          border-radius = mkLiteral "10px";
          background-color = mkLiteral "@alternate-background";
        };

        "#element" = {
          enabled = true;
          spacing = mkLiteral "14px";
          margin = mkLiteral "0px";
          padding = mkLiteral "9px 12px";
          border = mkLiteral "0px solid";
          border-radius = mkLiteral "12px";
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "@foreground-colour";
          cursor = mkLiteral "pointer";
        };

        "#element normal.normal" = {
          background-color = mkLiteral "var(normal-background)";
          text-color = mkLiteral "var(normal-foreground)";
        };

        "#element normal.urgent" = {
          background-color = mkLiteral "var(urgent-background)";
          text-color = mkLiteral "var(urgent-foreground)";
        };

        "#element normal.active" = {
          background-color = mkLiteral "var(active-background)";
          text-color = mkLiteral "var(active-foreground)";
        };

        "#element selected.normal" = {
          background-color = mkLiteral "var(selected-normal-background)";
          text-color = mkLiteral "var(selected-normal-foreground)";
        };

        "#element selected.urgent" = {
          background-color = mkLiteral "var(selected-urgent-background)";
          text-color = mkLiteral "var(selected-urgent-foreground)";
        };

        "#element selected.active" = {
          background-color = mkLiteral "var(selected-active-background)";
          text-color = mkLiteral "var(selected-active-foreground)";
        };

        "#element alternate.normal" = {
          background-color = mkLiteral "var(alternate-normal-background)";
          text-color = mkLiteral "var(alternate-normal-foreground)";
        };

        "#element alternate.urgent" = {
          background-color = mkLiteral "var(alternate-urgent-background)";
          text-color = mkLiteral "var(alternate-urgent-foreground)";
        };

        "#element alternate.active" = {
          background-color = mkLiteral "var(alternate-active-background)";
          text-color = mkLiteral "var(alternate-active-foreground)";
        };

        "#element-icon" = {
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "inherit";
          size = mkLiteral "28px";
          cursor = mkLiteral "inherit";
        };

        "#element-text" = {
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "inherit";
          highlight = mkLiteral "inherit";
          cursor = mkLiteral "inherit";
          vertical-align = mkLiteral "0.5";
          horizontal-align = mkLiteral "0.0";
        };
      };
  };
}
