{ pkgs, ... }: {
  programs.nixvim = {
    enable = true;

    defaultEditor = true;
    vimdiffAlias = true;
    viAlias = true;
    vimAlias = true;

    plugins.lz-n.enable = true;

    performance = {
      byteCompileLua = {
        enable = true;
        configs = true;
        initLua = true;
        luaLib = true;
        nvimRuntime = true;
        plugins = true;
      };

      combinePlugins = {
        enable = true;
        standalonePlugins = with pkgs; [
          vimPlugins.auto-pairs
          vimPlugins.rainbow
          vimPlugins.cmp-under-comparator
          vimPlugins.vim-commentary
        ];
      };
    };

    clipboard.providers.wl-copy.enable = true;
  };
}
