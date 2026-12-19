{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
  inherit (config.my.user) username;
in
{
  flake.nixosConfigurations.cypher = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.cypher ];
  };

  flake.modules.nixos.cypher = { pkgs, ... }: {
    imports = [
      inputs.disko.nixosModules.disko
      ./_hardware-configuration.nix
      ./_disko.nix
    ]
    ++ (with nixos; [
      nix
      locale
      boot
      kernel-hardening
      audio
      networking
      dns
      bluetooth
      sops
      wifi
      fonts
      palette
      theme
      account
      home-manager
      niri
      keyring
      howdy
      power
      zsh
      podman
      packages
      git
      ssh
      gaming
      nix-ld
      btop
      activation
      ephemeral-root
    ]);

    home-manager.users.${username}.imports = with homeManager; [
      home-manager
      palette
      theme
      git
      ssh
      niri
      alacritty
      swayidle
      wpaperd
      quickshell
      neovim
      sops
      apps
      gaming
      zsh
      fastfetch
      direnv
      nix-index
      btop
    ];

    networking.hostName = "cypher";

    boot = {
      # Arrow Lake iGPU (8086:7d51) is natively supported by i915; forcing the
      # xe driver here is still experimental on this platform (per Mesa) and
      # suspected of causing multi-second display freezes.
      initrd.kernelModules = [ "i915" ];

      extraModprobeConfig = ''
        options asus_wmi fnlock_default=N
      '';

      # the firmware hands over at full brightness and systemd-backlight only
      # restores the saved level after the root switch; dim the panel (max 400)
      # as soon as i915 registers it, for the PIN prompt
      initrd.services.udev.rules = ''
        ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="intel_backlight", ATTR{brightness}="60"
      '';
    };

    hardware.graphics = {
      enable = true;

      extraPackages = with pkgs; [
        intel-media-driver
        vpl-gpu-rt
        intel-compute-runtime
        level-zero
      ];
    };

    zramSwap.enable = true;

    services = {
      fwupd.enable = true;
      btrfs.autoScrub.enable = true;
    };

    # pending firmware updates and fwupd's client key
    preservation.preserveAt."/persist".directories = [
      {
        directory = "/var/lib/fwupd";
        user = "fwupd-refresh";
        group = "fwupd-refresh";
      }
    ];

    system.stateVersion = "26.11";
  };
}
