{ pkgs, ... }: {
  # Intel GPU stats in btop come from perf events, which need CAP_PERFMON.
  # /run/wrappers/bin is ahead of the user profile in PATH, so `btop` picks this up.
  security.wrappers.btop = {
    source = "${pkgs.btop}/bin/btop";
    capabilities = "cap_perfmon+ep";
    owner = "root";
    group = "root";
  };

  # CPU package power comes from RAPL energy counters, which are root-only by default.
  services.udev.extraRules = ''
    SUBSYSTEM=="powercap", ACTION=="add", RUN+="${pkgs.coreutils}/bin/chmod 0444 /sys%p/energy_uj"
  '';
}
