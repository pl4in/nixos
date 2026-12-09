{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      plugins.blink-cmp = {
        enable = true;
        settings = {
          fuzzy.prebuilt_binaries.download = false; # nixvim ships the built fuzzy lib
          keymap.preset = "super-tab";
          cmdline.completion.ghost_text.enabled = false;
          appearance.nerd_font_variant = "mono";

          completion = {
            ghost_text.enabled = false;
            documentation = {
              auto_show = true;
              auto_show_delay_ms = 0;
              window.scrollbar = false;
            };
            menu.scrollbar = false;
          };

          sources = {
            default = [
              "lsp"
              "path"
              "snippets"
              "buffer"
            ];
            per_filetype.lua.__raw = ''{ inherit_defaults = true, "lazydev" }'';
            providers.lazydev = {
              name = "LazyDev";
              module = "lazydev.integrations.blink";
              score_offset = 100;
            };
          };
        };
      };
    };
  };
}
