{ inputs, ... }:
{
  # what survives the root wipe is listed by the feature that owns it
  flake.modules.nixos.ephemeral-root = {
    imports = [ inputs.preservation.nixosModules.preservation ];

    fileSystems."/persist".neededForBoot = true;

    boot.initrd.systemd.services.wipe-root = {
      description = "Retire the old root subvolume and start from an empty one";
      wantedBy = [ "initrd.target" ];
      requires = [ "systemd-cryptsetup@root.service" ];
      # the /dev/mapper node can lag behind cryptsetup finishing
      after = [
        "systemd-cryptsetup@root.service"
        "dev-mapper-root.device"
      ];
      before = [ "sysroot.mount" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig.Type = "oneshot";

      script = ''
        set -euo pipefail

        top=/run/btrfs-top
        mkdir -p "$top"
        mount -t btrfs -o subvolid=5 /dev/mapper/root "$top"
        trap 'umount "$top"' EXIT

        old="$top/@nixos-old-roots"
        mkdir -p "$old"

        if [ -e "$top/@nixos-root" ]; then
          retired="$old/$(date +%Y-%m-%dT%H%M%S)"
          mv "$top/@nixos-root" "$retired"
          # age counts from retirement; the root's own mtime can be weeks old
          touch "$retired"
        fi

        find "$old" -mindepth 1 -maxdepth 1 -mtime +14 \
          -exec btrfs subvolume delete --recursive {} +

        btrfs subvolume create "$top/@nixos-root"
      '';
    };

    # the default state file sits directly in /var/lib and is replaced by
    # rename, so it gets its own persisted directory; without it the monthly
    # wtmp/btmp rotation never comes due
    services.logrotate.extraArgs = [
      "--state"
      "/var/lib/logrotate/status"
    ];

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
          "/var/lib/logrotate"
        ];
      };
    };

    systemd = {
      # a handy spot for mounting drives by hand, which nothing else recreates
      tmpfiles.rules = [ "d /mnt 0755 root root -" ];

      # it would unmount the persisted machine-id to "commit" it
      suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

      # a crashed process's memory can hold passwords and keys, and dumps would
      # sit in the persisted /var/lib/systemd; the journal still gets the
      # backtrace
      coredump.settings.Coredump.Storage = "none";
    };
  };
}
