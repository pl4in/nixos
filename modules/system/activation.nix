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

    # userborn's passwd files and uid/gid maps; in the initrd so they exist
    # before anything looks up a user
    preservation.preserveAt."/persist".directories = [
      {
        directory = "/var/lib/nixos";
        inInitrd = true;
      }
      "/var/lib/userborn"
    ];
  };
}
