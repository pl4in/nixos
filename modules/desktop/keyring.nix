{
  # Secret Service for gh, libsecret and portals, unlocked by the login password
  flake.modules.nixos.keyring =
    { lib, ... }:
    {
      # niri's module turns it on with mkDefault
      services.gnome.gnome-keyring.enable = false;

      services.oo7.enable = true;

      # niri's module routes secrets to gnome-keyring at normal priority
      xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal";
    };
}
