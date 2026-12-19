{
  # face unlock on the IR camera, for sudo and the lockscreen; login keeps the
  # password, which oo7 needs to unlock the keyring
  flake.modules.nixos.howdy =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      pam = "${config.security.pam.package}/lib/security";

      intent = pkgs.writers.makeScriptWriter {
        # isolated, so PYTHON* variables from sudo's caller reach nothing
        interpreter = "${lib.getExe pkgs.python3} -IS";
        check = pkgs.writers.writeDash "flake8" ''
          exec ${lib.getExe pkgs.python3Packages.flake8} --show-source "$1"
        '';
      } "howdy-intent" (builtins.readFile ./_intent.py);
    in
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
      security.pam.services.sudo = {
        howdy.enable = true;
        # a face alone shows presence, not intent: anything running as you
        # could sudo whenever you're looking. The Copilot key comes first, and
        # the camera only runs after it; every other path ends at the password.
        # Jumps only on success, as a jump on failure would count as the
        # stack's result and fail even a correct password after it.
        rules.auth =
          let
            inherit (config.security.pam.services.sudo.rules.auth.howdy) order;
          in
          {
            # pressed: skip the next rule, on to howdy
            howdy-intent = {
              order = order - 2;
              control = "[success=1 default=ignore]";
              modulePath = "${pam}/pam_exec.so";
              # as root, to read the keyboard
              args = [
                "seteuid"
                "quiet"
                "quiet_log"
                "${intent}"
              ];
            };
            # not pressed: skip howdy, on to the password
            howdy-skip = {
              order = order - 1;
              control = "[success=1 default=ignore]";
              modulePath = "${pam}/pam_permit.so";
            };
          };
      };

      # the waiting request, for the bar to show; only root writes it, so no
      # app can fake one
      systemd.tmpfiles.rules = [ "f /run/howdy-intent.json 0644 root root -" ];

      # enrolled face models
      preservation.preserveAt."/persist".directories = [ "/var/lib/howdy" ];
    };
}
