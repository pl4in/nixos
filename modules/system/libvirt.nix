{
  flake.modules.nixos.libvirt = {
    virtualisation.libvirtd.enable = true;
    programs.virt-manager.enable = true;

    # VM definitions, networks, nvram, secrets and the default image pool
    preservation.preserveAt."/persist".directories = [ "/var/lib/libvirt" ];
  };
}
