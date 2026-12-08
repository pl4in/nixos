{
  # sops opens decrypted secrets in $EDITOR; keep nvim from leaving copies in
  # swap (-n), shada registers (-i NONE) or persistent undo files
  home.sessionVariables.SOPS_EDITOR = "nvim -n -i NONE -c 'set noundofile'";

  programs.nixvim = {
    enable = true;

    defaultEditor = true;
    vimdiffAlias = true;
    viAlias = true;
    vimAlias = true;

    plugins.lz-n.enable = true;

    luaLoader.enable = true;

    performance = {
      byteCompileLua = {
        enable = true;
        configs = true;
        initLua = true;
        luaLib = true;
        nvimRuntime = true;
        plugins = true;
      };

      combinePlugins.enable = true;
    };

    clipboard.providers.wl-copy.enable = true;
  };
}
