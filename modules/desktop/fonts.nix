{
  flake.modules.nixos.fonts =
    { pkgs, ... }:
    {
      console = {
        font = "ter-132b";
        keyMap = "us";
        packages = with pkgs; [ terminus_font ];
      };

      fonts = {
        packages = with pkgs; [
          geist-font
          nerd-fonts.geist-mono
          # fallback for scripts Geist doesn't cover, and emoji
          noto-fonts
        ];

        # keep in step with palette.fonts in modules/desktop/palette.nix
        fontconfig.defaultFonts = {
          sansSerif = [
            "Geist"
            "Noto Sans"
          ];
          serif = [
            "Geist Serif"
            "Noto Serif"
          ];
          monospace = [ "GeistMono Nerd Font" ];
        };
      };
    };
}
