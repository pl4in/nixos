{
  flake.modules.nixos.networking = {
    networking = {
      networkmanager = {
        enable = true;
        ethernet.macAddress = "random";
        wifi = {
          macAddress = "random";
          scanRandMacAddress = true;
        };
        # it would name the machine to every network joined
        settings.connection = {
          "ipv4.dhcp-send-hostname" = false;
          "ipv6.dhcp-send-hostname" = false;
        };
      };
    };

    # globs: interfaces that exist before sysctl runs keep their own value, and
    # IPv6 checks only that
    boot.kernel.sysctl = {
      "net.ipv4.conf.*.accept_redirects" = 0;
      "net.ipv6.conf.*.accept_redirects" = 0;
    };

    systemd.services.NetworkManager-wait-online.enable = false;

    # secret_key (stable MAC/IPv6 addresses) and leases; networks joined by
    # hand, which the sops profiles don't cover
    preservation.preserveAt."/persist".directories = [
      "/var/lib/NetworkManager"
      {
        directory = "/etc/NetworkManager/system-connections";
        mode = "0700";
      }
    ];
  };
}
