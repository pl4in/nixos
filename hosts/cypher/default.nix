{
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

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
}
