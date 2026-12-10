{ inputs, ... }:
{
  # what survives the root wipe is listed by the feature that owns it
  flake.modules.nixos.ephemeral-root = {
    imports = [ inputs.preservation.nixosModules.preservation ];

    fileSystems."/persist".neededForBoot = true;

    preservation = {
      enable = true;

      # whole directories: files replaced by rename can't be bind mounts
      preserveAt."/persist" = {
        files = [
          {
            file = "/etc/machine-id";
            inInitrd = true;
            mode = "0444";
          }
        ];

        directories = [
          # pcrlock.json (TPM policy), credential.secret, random-seed, timers;
          # read by PID 1, hence the initrd
          {
            directory = "/var/lib/systemd";
            inInitrd = true;
          }
          "/var/log"
          "/var/lib/lastlog"
        ];
      };
    };

    # it would unmount the persisted machine-id to "commit" it
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

    # coredumps live in the persisted /var/lib/systemd
    systemd.coredump.settings.Coredump.MaxUse = "1G";
  };
}
