{ pkgs, lib, ... }: {
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nix.nixPath = lib.mkForce [
    "nixpkgs=flake:nixpkgs"
  ];

  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";

    };
    optimise.automatic = true;
  };

  i18n.defaultLocale = "en_US.UTF-8";
  time.timeZone = "Asia/Kolkata";

  environment.systemPackages = with pkgs; [
    vim
    git
  ];
}
