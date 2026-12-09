{
  flake.modules.homeManager.neovim =
    let
      map = action: desc: {
        inherit action;
        options.desc = desc;
      };
    in
    {
      programs.nixvim = {
        plugins.web-devicons.enable = true;

        # live_grep / grep_string shell out to rg; put it on nvim's PATH
        dependencies.ripgrep.enable = true;

        plugins.telescope = {
          enable = true;

          # not lazy-loaded so file-browser can replace netrw for `nvim <dir>`
          extensions = {
            file-browser = {
              enable = true;
              settings.hijack_netrw = true;
            };
            fzf-native.enable = true;
          };

          keymaps = {
            "<leader>fb" = map "file_browser path=%:p:h select_buffer=true" "File browser";
            "<leader>ff" = map "find_files" "Files";
            "<leader>fw" = map "grep_string" "Word under cursor";
            "<leader>fh" = map "help_tags" "Help";
            "<leader>fd" = map "diagnostics" "Diagnostics";
            "<leader>fr" = map "resume" "Resume last search";
            "<leader>gs" = map "live_grep" "Grep search";
            "<leader>sr" = map "registers" "Registers";
            "<leader><leader>" = map "buffers" "Buffers";
          };
        };
      };
    };
}
