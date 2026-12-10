{
  flake.modules.nixos.podman =
    { pkgs, ... }:
    {
      # only used rootless (state in ~/.local/share/containers), so
      # /var/lib/containers isn't persisted
      virtualisation = {
        containers.enable = true;
        podman = {
          enable = true;
          dockerCompat = true;
          defaultNetwork.settings.dns_enabled = true;
        };
      };

      environment.systemPackages = [ pkgs.podman-compose ];
    };
}
