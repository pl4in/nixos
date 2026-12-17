{ config, ... }:
let
  inherit (config.my.user) username;
in
{
  flake.modules.nixos.power =
    { pkgs, ... }:
    let
      sleepUnits = [
        "systemd-suspend.service"
        "systemd-hibernate.service"
        "systemd-hybrid-sleep.service"
        "systemd-suspend-then-hibernate.service"
      ];
    in
    {
      services.thermald.enable = true;

      services.tlp = {
        enable = true;

        settings = {
          STOP_CHARGE_THRESH_BAT0 = 85;

          TLP_PROFILE_AC = "PRF";
          PLATFORM_PROFILE_ON_AC = "performance";
          CPU_SCALING_GOVERNOR_ON_AC = "powersave";
          CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
          CPU_HWP_DYN_BOOST_ON_AC = 1;

          TLP_PROFILE_BAT = "BAL";
          PLATFORM_PROFILE_ON_BAT = "balanced";
          CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
          CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
          CPU_HWP_DYN_BOOST_ON_BAT = 1;
        };
      };

      # logind sleeps once its delay window ends, locked or not; sleeping needs
      # this to succeed, so a lockscreen that never comes up cancels the sleep
      # instead of leaving the session open on resume. Covers every way to
      # sleep: the lid, the idle timeout and a manual systemctl suspend.
      systemd.services.lock-before-sleep = {
        description = "Wait for the lockscreen before sleeping";
        before = sleepUnits;
        requiredBy = sleepUnits;
        path = [
          pkgs.coreutils
          pkgs.systemd
        ];
        serviceConfig.Type = "oneshot";
        script = ''
          # the graphical session, if any; without one there's nothing to lock
          session=$(loginctl show-user ${username} -p Display --value 2>/dev/null) || exit 0
          [ -n "$session" ] || exit 0
          # written by the lockscreen once the compositor confirms the lock
          marker=/run/user/$(id -u ${username})/quickshell-lock-active

          locked() {
            for _ in $(seq $(($1 * 10))); do
              [ -e "$marker" ] && return 0
              sleep 0.1
            done
            return 1
          }

          locked 2 && exit 0
          # a lock request that was missed or came too early
          loginctl lock-session "$session"
          locked 5 && exit 0
          echo "the lockscreen didn't come up; not sleeping" >&2
          exit 1
        '';
      };
    };
}
