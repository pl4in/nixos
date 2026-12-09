{
  flake.modules.homeManager.neovim =
    { palette, ... }:
    let
      p = palette;
      # transparent sections so the terminal's frosted glass shows through,
      # neutral text, and the accent only on the mode -- like the bar
      section = fg: {
        inherit fg;
        bg = "NONE";
      };
      mode = section p.accent // {
        gui = "bold";
      };
      quiet = {
        a = mode;
        b = section p.subtext0;
        c = section p.overlay1;
      };
    in
    {
      programs.nixvim = {
        plugins.lualine = {
          enable = true;
          settings.options = {
            globalstatus = true;
            component_separators = {
              left = "";
              right = "";
            };
            section_separators = {
              left = "";
              right = "";
            };
            theme = {
              normal = quiet;
              insert = quiet;
              visual = quiet;
              replace = quiet;
              command = quiet;
              inactive = {
                a = section p.overlay0;
                b = section p.overlay0;
                c = section p.overlay0;
              };
            };
          };
        };
      };
    };
}
