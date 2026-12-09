{
  flake.modules.nixos.btop = { pkgs, ... }: {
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
  };

  flake.modules.homeManager.btop = {
    programs.btop = {
      enable = true;
      package = null; # binary comes from the cap_perfmon wrapper in the nixos half of this file
      settings = {
        "update_ms" = 100;
        "color_theme" = "catppuccin-mocha";
        "theme_background" = false;
      };

      themes = {
        catppuccin-mocha = ''
          theme[main_bg]="#1e1e2e"
          theme[main_fg]="#cdd6f4"
          theme[title]="#cdd6f4"
          theme[hi_fg]="#f38ba8"
          theme[selected_bg]="#585b70"
          theme[selected_fg]="#f5e0dc"
          theme[inactive_fg]="#6c7086"
          theme[graph_text]="#cdd6f4"
          theme[meter_bg]="#45475a"
          theme[proc_misc]="#94e2d5"

          theme[cpu_box]="#89b4fa"
          theme[mem_box]="#a6e3a1"
          theme[net_box]="#f5c2e7"
          theme[proc_box]="#89dceb"
          theme[div_line]="#313244"

          theme[temp_start]="#a6e3a1"
          theme[temp_mid]="#f9e2af"
          theme[temp_end]="#f38ba8"

          theme[cpu_start]="#a6e3a1"
          theme[cpu_mid]="#f9e2af"
          theme[cpu_end]="#f38ba8"

          theme[free_start]="#89dceb"
          theme[free_mid]="#89b4fa"
          theme[free_end]="#cba6f7"

          theme[cached_start]="#94e2d5"
          theme[cached_mid]="#89dceb"
          theme[cached_end]="#89b4fa"

          theme[available_start]="#f9e2af"
          theme[available_mid]="#fab387"
          theme[available_end]="#f38ba8"

          theme[used_start]="#a6e3a1"
          theme[used_mid]="#94e2d5"
          theme[used_end]="#89b4fa"

          theme[download_start]="#89b4fa"
          theme[download_mid]="#b4befe"
          theme[download_end]="#cba6f7"

          theme[upload_start]="#fab387"
          theme[upload_mid]="#f9e2af"
          theme[upload_end]="#a6e3a1"

          theme[process_start]="#89b4fa"
          theme[process_mid]="#cba6f7"
          theme[process_end]="#f38ba8"
        '';
      };
    };
  };
}
