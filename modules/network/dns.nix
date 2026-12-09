{
  # all DNS goes through a local dnscrypt-proxy; NetworkManager is told to
  # leave resolv.conf alone
  flake.modules.nixos.dns = {
    networking = {
      nameservers = [
        "127.0.0.1"
        "::1"
      ];

      networkmanager.dns = "none";
    };

    services.dnscrypt-proxy = {
      enable = true;
      settings = {
        listen_addresses = [
          "127.0.0.1:53"
          "[::1]:53"
        ];

        ipv6_servers = true;
        require_dnssec = true;

        sources.public-resolvers = {
          urls = [
            "https://raw.githubusercontent.com/DNSCrypt/dnscrypt-resolvers/master/v3/public-resolvers.md"
            "https://download.dnscrypt.info/resolvers-list/v3/public-resolvers.md"
          ];
          cache_file = "/var/cache/dnscrypt-proxy/public-resolvers.md";
          minisign_key = "RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3";
        };

        server_names = [
          "cloudflare"
          "cloudflare-ipv6"
        ];

      };
    };
  };
}
