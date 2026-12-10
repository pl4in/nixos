{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      plugins = {
        rainbow-delimiters.enable = true;

        nvim-autopairs = {
          enable = true;
          lazyLoad.settings.event = [ "InsertEnter" ];
          settings.check_ts = true;
          # space inside an empty pair pads both sides: [|] -> [ | ]
          # backspace removes both spaces, typing the closer skips over " ]"
          luaConfig.post = ''
            local npairs = require("nvim-autopairs")
            local Rule = require("nvim-autopairs.rule")
            local cond = require("nvim-autopairs.conds")
            local brackets = { { "(", ")" }, { "[", "]" }, { "{", "}" } }
            local empty, padded = {}, {}
            for _, b in ipairs(brackets) do
              table.insert(empty, b[1] .. b[2])
              table.insert(padded, b[1] .. "  " .. b[2])
            end
            npairs.add_rules({
              Rule(" ", " ")
                :with_pair(function(opts)
                  return vim.tbl_contains(empty, opts.line:sub(opts.col - 1, opts.col))
                end)
                :with_move(cond.none())
                :with_cr(cond.none())
                :with_del(function(opts)
                  local col = vim.api.nvim_win_get_cursor(0)[2]
                  return vim.tbl_contains(padded, opts.line:sub(col - 1, col + 2))
                end),
            })
            for _, b in ipairs(brackets) do
              npairs.add_rules({
                Rule(b[1] .. " ", " " .. b[2])
                  :with_pair(cond.none())
                  :with_move(function(opts) return opts.char == b[2] end)
                  :with_del(cond.none())
                  :use_key(b[2]),
              })
            end
          '';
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
