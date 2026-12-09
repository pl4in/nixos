{ lib, ... }:
{
  # who the machine belongs to; read by any module as config.my.user
  options.my.user = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
  };

  config.my.user = {
    username = "pranay";
    fullname = "Pranay A.";
    email = "31382047+pl4in@users.noreply.github.com";
  };
}
