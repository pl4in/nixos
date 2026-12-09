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
  };
}
