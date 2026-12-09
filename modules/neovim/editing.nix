{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      plugins = {
        rainbow-delimiters.enable = true;

        nvim-autopairs = {
          enable = true;
          lazyLoad.settings.event = [ "InsertEnter" ];
          settings.check_ts = true;
        };

        # treesitter textobject queries, consumed by mini.ai below
        treesitter-textobjects.enable = true;

        mini-ai = {
          enable = true;
          settings = {
            n_lines = 500;
            custom_textobjects = {
              # af/if: function, ac/ic: class, ao/io: block/conditional/loop
              f.__raw = ''require("mini.ai").gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" })'';
              c.__raw = ''require("mini.ai").gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" })'';
              o.__raw = ''
                require("mini.ai").gen_spec.treesitter({
                  a = { "@block.outer", "@conditional.outer", "@loop.outer" },
                  i = { "@block.inner", "@conditional.inner", "@loop.inner" },
                })
              '';
            };
          };
        };

        # sa (add), sd (delete), sr (replace), sf/sF (find), sh (highlight)
        mini-surround.enable = true;
      };

      autoGroups.highlight_yank.clear = true;
      autoCmd = [
        {
          event = "TextYankPost";
          group = "highlight_yank";
          callback.__raw = "function() vim.hl.on_yank() end";
        }
      ];
    };
  };
}
