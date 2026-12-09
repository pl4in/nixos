{ config, ... }:
let
  inherit (config.my) user;
in
{
  flake.modules.homeManager.wpaperd = { pkgs, ... }: {
    services.wpaperd =
      let
        overviewWallpaper = pkgs.writeShellScript "overview-wallpaper" ''
          set -e

          SRC="$2"
          OUT="$HOME/.cache/overview-wallpaper.png"

          [ -f "$SRC" ] || exit 0

          ${pkgs.imagemagick}/bin/magick "$SRC" -blur 0x40 "$OUT"

          ${pkgs.procps}/bin/pkill -x swaybg || true
          ${pkgs.swaybg}/bin/swaybg -i "$OUT" -m fill &
        '';
      in
      {
        enable = true;
        settings = {
          default = {
            mode = "center";
            sorting = "random";
            queue-size = 50;

            # the old wallpaper blurs out as the new one comes into focus --
            # the frosted-glass idea, applied to the wallpaper itself
            transition-time = 1200;
            transition.linear-blur.intensity = 0.12;
          };

          any = {
            path = "/home/${user.username}/Pictures/wallpapers";
            exec = "${overviewWallpaper}";
          };
        };
      };
  };
}
