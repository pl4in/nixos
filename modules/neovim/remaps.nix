{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      globals.mapleader = " ";

      keymaps = [
        {
          key = "<leader>pv";
          mode = "n";
          action = "<cmd>Telescope file_browser path=%:p:h select_buffer=true<CR>";
          options.desc = "File browser";
        }
        {
          key = "<leader>of";
          mode = "n";
          action.__raw = "vim.diagnostic.open_float";
          options.desc = "Diagnostic float";
        }
      ];
    };
  };
}
