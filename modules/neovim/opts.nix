{
  flake.modules.homeManager.neovim = {
    programs.nixvim = {
      opts = {
        guicursor = "a:hor20";

        nu = true;
        relativenumber = true;
        cursorline = true;

        tabstop = 2;
        softtabstop = 2;
        shiftwidth = 2;
        expandtab = true;

        wrap = false;
        breakindent = true;

        swapfile = true;
        backup = false;
        undofile = true;

        hlsearch = false;
        incsearch = true;
        ignorecase = true;
        smartcase = true;
        inccommand = "split";

        splitright = true;
        splitbelow = true;

        list = true;
        listchars = {
          tab = "» ";
          trail = "·";
          nbsp = "␣";
        };

        foldlevelstart = 99;
        confirm = true;

        scrolloff = 10;
        signcolumn = "number";
        winborder = "rounded";

        updatetime = 250;
      };
    };
  };
}
