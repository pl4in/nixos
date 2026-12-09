{
  flake.modules.homeManager.neovim =
    { pkgs, ... }:

    {
      programs.nixvim = {
        plugins.conform-nvim = {
          enable = true;
          lazyLoad.settings.event = [
            "BufReadPre"
            "BufNewFile"
          ];

          settings = {
            formatters = {
              clang-format = {
                command = "${pkgs.clang-tools}/bin/clang-format";
              };
              ruff_organize_imports = {
                command = "${pkgs.ruff}/bin/ruff";
              };
              ruff_format = {
                command = "${pkgs.ruff}/bin/ruff";
              };
              stylua = {
                command = "${pkgs.stylua}/bin/stylua";
              };
              nixfmt = {
                command = "${pkgs.nixfmt}/bin/nixfmt";
              };
              rustfmt = {
                command = "${pkgs.rustfmt}/bin/rustfmt";
              };
            };

            formatters_by_ft = {
              c = [ "clang-format" ];
              cpp = [ "clang-format" ];
              nix = [ "nixfmt" ];
              python = [
                "ruff_organize_imports"
                "ruff_format"
              ];
              lua = [ "stylua" ];
              rust = [ "rustfmt" ];
            };

            format_on_save = {
              timeout_ms = 1500;
              lsp_format = "fallback";
            };
          };
        };
      };
    };
}
