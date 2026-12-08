{ ... }: {
  imports = [
    ./core.nix
    ./opts.nix
    ./theme.nix
    ./treesitter.nix
    ./remaps.nix
    ./lualine.nix
    ./telescope.nix
    ./lsp.nix
    ./conform.nix
    ./editing.nix
    ./noice.nix
    ./blink.nix
  ];
}
