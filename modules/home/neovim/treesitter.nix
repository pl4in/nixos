{
  programs.nixvim = {
    plugins.treesitter = {
      enable = true;
      lazyLoad.settings.event = [
        "BufWinEnter"
      ];
      settings.highlight.enable = true;
    };
  };
}
