let
  # compression and noatime apply filesystem-wide on btrfs; repeated per
  # subvolume so every mount reads the same
  btrfsOptions = [
    "compress=zstd"
    "noatime"
  ];
in
{
  disko.devices = {
    disk = {
      main = {
        type = "disk";
        device = "/dev/nvme0n1";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            luks = {
              size = "100%";
              content = {
                type = "luks";
                name = "root";
                settings = {
                  allowDiscards = true;
                  # skip dm-crypt's internal queues; they mostly add latency on NVMe
                  bypassWorkqueues = true;
                };
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  subvolumes = {
                    "@nixos-root" = {
                      mountpoint = "/";
                      mountOptions = btrfsOptions;
                    };
                    "@nixos-home" = {
                      mountpoint = "/home";
                      mountOptions = btrfsOptions;
                    };
                    "@nixos-var" = {
                      mountpoint = "/var";
                      mountOptions = btrfsOptions;
                    };
                    "@nixos-nix" = {
                      mountpoint = "/nix";
                      mountOptions = btrfsOptions;
                    };
                    # neededForBoot is set in ephemeral-root.nix; disko can't
                    "@nixos-persist" = {
                      mountpoint = "/persist";
                      mountOptions = btrfsOptions;
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
