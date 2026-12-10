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
      };

      firewall.enable = false;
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
