{
  config,
  lib,
  pkgs,
  ...
}:

let
  quickshell = lib.getExe config.programs.quickshell.package;

  beforeSleep = pkgs.writeShellScriptBin "before-sleep-lock" ''
    set -e

    ${lib.getExe' pkgs.util-linux "rfkill"} block bluetooth
    ${lib.getExe' pkgs.systemd "loginctl"} lock-session

    i=0
    while [ "$i" -lt 30 ]; do
      [ -e "''${XDG_RUNTIME_DIR:-/tmp}/quickshell-lock-active" ] && break
      sleep 0.1
      i=$((i + 1))
    done
  '';
in
{
  services.swayidle = {
    enable = true;

    events = {
      before-sleep = lib.getExe beforeSleep;

      lock =
        "${lib.getExe' pkgs.procps "pidof"} qs >/dev/null || ${quickshell} -c lockscreen";

      after-resume =
        "${lib.getExe' pkgs.util-linux "rfkill"} unblock wlan";
    };

    timeouts = [
      {
        timeout = 120;

        command =
          "${lib.getExe pkgs.brightnessctl} -s set 10";

        resumeCommand =
          "${lib.getExe pkgs.brightnessctl} -r";
      }

      {
        timeout = 300;

        command =
          "${lib.getExe' pkgs.systemd "loginctl"} lock-session";
      }

      {
        timeout = 420;

        command =
          "${lib.getExe' pkgs.systemd "systemctl"} suspend";
      }
    ];
  };
}
