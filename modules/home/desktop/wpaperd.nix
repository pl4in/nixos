{ pkgs, vars, ... }: {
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
        };

        any = {
          path = "/home/${vars.user.username}/Pictures/wallpapers";
          exec = "${overviewWallpaper}";
        };
      };
    };
}
