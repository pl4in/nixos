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
    initrd.kernelModules = [ "xe" ];

    kernelParams = [
      "i915.force_probe=!7d51"
      "xe.force_probe=7d51"
    ];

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

  system.stateVersion = "26.11";
}
