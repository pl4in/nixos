{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
  inherit (config.my.user) username;
in
{
  flake.nixosConfigurations.cypher = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.cypher ];
  };

  # everything that makes up cypher: the features it runs, the home modules
  # its user gets, and the bits that are specific to this hardware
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
      audio
      networking
      dns
      bluetooth
      sops
      wifi
      fonts
      account
      home-manager
      niri
      power
      zsh
      virtualisation
      packages
      git
      gaming
      nix-ld
      btop
      activation
    ]);

    home-manager.users.${username}.imports = with homeManager; [
      home-manager
      palette
      theme
      git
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

    system.stateVersion = "26.11";
  };
}
