{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [ ./hardware-configuration.nix ];

  boot.kernelParams = [
    "i915.force_probe=!7d51"
    "xe.force_probe=7d51"
  ];
  boot.extraModprobeConfig = ''
    options asus_wmi fnlock_default=N
  '';

  boot.initrd.kernelModules = [ "xe" ];

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
      intel-compute-runtime
    ];
  };

  system.stateVersion = "26.11";
}
