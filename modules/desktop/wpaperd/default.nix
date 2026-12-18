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

        # frost.glsl as an extra transition; wpaperd compiles its shaders in
        package = pkgs.wpaperd.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            cp ${./frost.glsl} daemon/src/render/shaders/Frost.glsl
            substituteInPlace daemon/src/render/transition.rs --replace-fail \
              'Fade{} => 300,' \
              'Fade{} => 300, Frost { strength: f32 = ("strength", 0.035), smoothness: f32 = ("smoothness", 0.35) } => 1400,'
          '';
        });

        settings = {
          default = {
            mode = "center";
            sorting = "random";
            queue-size = 50;

            transition-time = 1400;
            transition.frost = { };
          };

          any = {
            path = "/home/${user.username}/Pictures/wallpapers";
            exec = "${overviewWallpaper}";
          };
        };
      };
  };
}
