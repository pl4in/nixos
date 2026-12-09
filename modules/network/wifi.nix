{
  flake.modules.nixos.wifi =
    { config, ... }:
    let
      inherit (config.sops) placeholder;
    in
    {
      # network names and passwords both stay in sops; the names give away who and where
      sops.secrets = {
        "wifi/home/ssid" = { };
        "wifi/home/psk" = { };
        "wifi/kfc/ssid" = { };
        "wifi/kfc/psk" = { };
      };

      # values are single-quoted so systemd's EnvironmentFile parser keeps them
      # verbatim; this breaks if a value ever contains a single quote
      sops.templates."networkmanager.env" = {
        content = ''
          HOME_SSID='${placeholder."wifi/home/ssid"}'
          HOME_PSK='${placeholder."wifi/home/psk"}'
          KFC_SSID='${placeholder."wifi/kfc/ssid"}'
          KFC_PSK='${placeholder."wifi/kfc/psk"}'
        '';
        restartUnits = [ "NetworkManager-ensure-profiles.service" ];
      };

      networking.networkmanager.ensureProfiles = {
        environmentFiles = [ config.sops.templates."networkmanager.env".path ];

        profiles = {
          home = {
            connection = {
              id = "Home";
              uuid = "0d2e6dcf-c6b4-4778-835d-1cb05a134f48";
              type = "wifi";
            };
            wifi = {
              mode = "infrastructure";
              ssid = "$HOME_SSID";
            };
            wifi-security = {
              key-mgmt = "wpa-psk";
              psk = "$HOME_PSK";
            };
            ipv4.method = "auto";
            ipv6.method = "auto";
          };

          kfc = {
            connection = {
              id = "KFC";
              uuid = "1e59387a-dc82-4d53-b6e5-7242b9f15afc";
              type = "wifi";
            };
            wifi = {
              mode = "infrastructure";
              ssid = "$KFC_SSID";
            };
            wifi-security = {
              key-mgmt = "sae";
              psk = "$KFC_PSK";
            };
            ipv4.method = "auto";
            ipv6.method = "auto";
          };
        };
      };
    };
}
