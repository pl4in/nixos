{
  flake.modules.homeManager.neovim =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    let
      flake = ''(builtins.getFlake "${config.home.homeDirectory}/nixos")'';
      host = osConfig.networking.hostName;
    in
    {
      programs.nixvim = {
        diagnostic.settings.virtual_text.prefix = "●";

        lsp.inlayHints.enable = true;

        plugins.rustaceanvim.enable = true;

        plugins.lazydev.enable = true;

        plugins.lsp = {
          enable = true;

          lazyLoad.settings.event = [
            "BufReadPre"
            "BufNewFile"
          ];

          servers = {
            clangd.enable = true;
            pyright.enable = true;
            lua_ls.enable = true;
            nixd = {
              enable = true;
              settings = {
                nixpkgs.expr = "import ${flake}.inputs.nixpkgs { }";
                formatting.command = [ "${pkgs.nixfmt}/bin/nixfmt" ];
                options = {
                  nixos.expr = "${flake}.nixosConfigurations.${host}.options";
                  home_manager.expr = "${flake}.nixosConfigurations.${host}.options.home-manager.users.type.getSubOptions [ ]";
                };
              };
            };
          };

          # K, grn, gra, grr, gri, gO are Neovim defaults
          keymaps.lspBuf = {
            gd = "definition";
            gD = "declaration";
          };
        };

        highlight = {
          DiagnosticVirtualTextWarn.bg = "NONE";
          DiagnosticVirtualTextInfo.bg = "NONE";
          DiagnosticVirtualTextError.bg = "NONE";
          DiagnosticVirtualTextHint.bg = "NONE";
          DiagnosticVirtualTextOk.bg = "NONE";
        };
      };
    };
}
