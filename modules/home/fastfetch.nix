{ ... }: {
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        source = "nixos_small";
      };

      display = {
        separator = "  ";
      };

      modules = [
        "title"
        {
          type = "os";
          key = "os    ";
          keyColor = "red";
        }
        {
          type = "kernel";
          key = "kernel";
          keyColor = "green";
        }
        {
          type = "packages";
          key = "pkgs  ";
          keyColor = "blue";
        }
        {
          type = "uptime";
          format = "{?days}{days}d {?}{hours}h {minutes}m";
          key = "uptime";
          keyColor = "magenta";
        }
        {
          type = "memory";
          key = "memory";
          keyColor = "cyan";
        }
        {
          type = "disk";
          folders = "/";
          key = "disk  ";
          keyColor = "yellow";
        }
      ];
    };
  };
}
