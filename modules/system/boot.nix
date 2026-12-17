{ inputs, ... }:
{
  flake.modules.nixos.boot =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      # nixpkgs gives every module a deterministic kmodigest certificate (no
      # private key exists); this image has the certificates of exactly the
      # modules this system ships, so it can verify them
      image = config.boot.kernelPackages.rebuildImage { inherit (config.system) modulesTree; };
      kernel = "${image}/${config.system.boot.loader.kernelFile}";
    in
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      # lanzaboote builds the UKI from bootspec's kernel, which points at the
      # stock image; the rebuilt one depends on the modules tree, so it can't
      # replace boot.kernelPackages.kernel without a cycle
      boot.bootspec.writer = lib.mkForce ''
        ${options.boot.bootspec.writer.default}
        ${lib.getExe pkgs.buildPackages.jq} --sort-keys --arg kernel ${kernel} \
          '."org.nixos.bootspec.v1".kernel = $kernel' $out/boot.json > $out/boot.json.new
        mv $out/boot.json.new $out/boot.json
      '';
      system.systemBuilderCommands = lib.mkAfter ''
        ln -sf -- ${kernel} $out/kernel
      '';

      boot = {
        loader = {
          systemd-boot.enable = lib.mkForce false;
          efi.canTouchEfiVariables = true;
          timeout = 0;
        };

        kernelPackages = pkgs.linuxPackages_zen;

        # enforces module signatures too, which the rebuilt image can verify;
        # also blocks kexec, /dev/mem, raw I/O ports and MSR writes
        kernelParams = [
          "lockdown=integrity"
          # the kernel leaves the IOMMU off by default; the firmware's Thunderbolt
          # opt-in turns it on for external devices only, leaving internal ones
          # (wifi, bluetooth, NVMe) able to DMA into all of memory
          "intel_iommu=on"
        ];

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
