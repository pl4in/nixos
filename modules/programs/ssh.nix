{ config, ... }:
let
  inherit (config.my) user;
in
{
  # the ssh key lives in the TPM, served by ssh-tpm-agent
  flake.modules.nixos.ssh =
    { config, ... }:
    {
      security.tpm2.enable = true;

      users.users.${user.username}.extraGroups = [ config.security.tpm2.tssGroup ];

      # only one agent can own SSH_AUTH_SOCK; gnome-keyring would start this one
      services.gnome.gcr-ssh-agent.enable = false;
    };

  # loads every *.tpm key in ~/.ssh
  flake.modules.homeManager.ssh = {
    services.ssh-tpm-agent.enable = true;
  };
}
