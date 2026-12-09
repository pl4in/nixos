{
  flake.modules.nixos.virtualisation = { pkgs, ... }: {
    virtualisation = {
      containers.enable = true;
      podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
      };

      libvirtd.enable = false;
    };

    programs.virt-manager.enable = false;

    environment.systemPackages = with pkgs; [
      podman-compose
      dnsmasq
    ];
  };
}
