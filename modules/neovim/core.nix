{ inputs, ... }:
{
  flake.modules.homeManager.neovim = {
    imports = [ inputs.nixvim.homeModules.nixvim ];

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
  };
}
