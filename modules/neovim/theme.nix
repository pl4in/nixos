{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      colorschemes.catppuccin = {
        enable = true;
        settings = {
          flavour = "mocha";
          transparent_background = true;
          integrations = {
            blink_cmp = true;
            mini.enabled = true;
            noice = true;
            rainbow_delimiters = true;
            telescope.enabled = true;
            treesitter = true;
          };
        };
      };
    };
  };
}
