{
  # face unlock on the IR camera, for sudo and the lockscreen; login keeps the
  # password, which oo7 needs to unlock the keyring
  flake.modules.nixos.howdy =
    { pkgs, ... }:
    {
      services.howdy = {
        enable = true;
        control = "sufficient";

        # opencv4Full's GUI and extra modules take ~160ms more to import on
        # every check; only `howdy test`'s preview window needs them
        package = pkgs.howdy.overrideAttrs (old: {
          passthru = old.passthru // {
            pythonDeps = map (dep: if dep == "opencv4Full" then "opencv4" else dep) old.passthru.pythonDeps;
          };
        });

        settings.video = {
          # the IR camera; /dev/videoN numbering isn't stable
          device_path = "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:9:1.2-video-index0";
          # detection runs on a 2x upscale, so a face at laptop distance stays
          # well above the detector's minimum; ~30ms less per frame than 320
          max_height = 240;
          # share of near-black pixels above which a frame is skipped unseen;
          # the emitter only reaches what's close, so with the room behind you
          # out of its range a usable frame is often ~70% black
          dark_threshold = 90;
        };
      };

      # every PAM service by default, including login and polkit
      security.pam.howdy.enable = false;
      security.pam.services.sudo.howdy.enable = true;

      # enrolled face models
      preservation.preserveAt."/persist".directories = [ "/var/lib/howdy" ];
    };
}
