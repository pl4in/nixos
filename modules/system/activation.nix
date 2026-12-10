{
  flake.modules.nixos.activation = {
    system = {
      etc.overlay.enable = true;
      nixos-init.enable = true;
    };

    services.userborn = {
      enable = true;
      passwordFilesLocation = "/var/lib/nixos";
    };
  };
}
