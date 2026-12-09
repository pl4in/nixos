{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      plugins.noice = {
        enable = true;

        settings = {
          presets = {
            bottom_search = true;
            command_palette = true;
            long_message_to_split = true;
            inc_rename = false;
          };

          lsp = {
            hover.enabled = false;
            signature.enabled = false;
            override = {
              "vim.lsp.util.convert_input_to_markdown_lines" = true;
              "vim.lsp.util.stylize_markdown" = true;
            };
          };
        };
      };
    };
  };
}
