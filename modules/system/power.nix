{
  flake.modules.nixos.power = { ... }: {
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
  };
}
