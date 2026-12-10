{ inputs, ... }:
{
  flake.modules.nixos.boot = { lib, pkgs, ... }: {
    imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

    boot = {
      loader = {
        systemd-boot.enable = lib.mkForce false;
        efi.canTouchEfiVariables = true;
        timeout = 0;
      };

      kernelPackages = pkgs.linuxPackages_zen;

      lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";

        configurationLimit = 4;

        measuredBoot = {
          enable = true;
          pcrs = [
            0
            4
            7
          ];
        };
      };
    };

    environment = {
      systemPackages = with pkgs; [ sbctl ];
      etc."kernel/entry-token".text = "nixos\n";
    };

    # Secure Boot keys, and the measurements the TPM policy is built from
    preservation.preserveAt."/persist".directories = [
      "/var/lib/sbctl"
      "/var/lib/pcrlock.d"
    ];
  };
}
