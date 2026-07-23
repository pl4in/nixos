{
  programs.nixvim = {
    diagnostic.settings = {
      virtual_text = {
        prefix = "●";
      };

      float = {
        border = [
          [
            "╭"
            "FloatBorder"
          ]
          [
            "─"
            "FloatBorder"
          ]
          [
            "╮"
            "FloatBorder"
          ]
          [
            "│"
            "FloatBorder"
          ]
          [
            "╯"
            "FloatBorder"
          ]
          [
            "─"
            "FloatBorder"
          ]
          [
            "╰"
            "FloatBorder"
          ]
          [
            "│"
            "FloatBorder"
          ]
        ];
      };
    };

    plugins.rustaceanvim = {
      enable = true;
    };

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
        nixd.enable = true;
      };

      keymaps = {
        lspBuf = {
          gd = "definition";
          gD = "declaration";
          K = "hover";
          gi = "implementation";
        };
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
}
