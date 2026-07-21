{ pkgs, lib, ... }: {
  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    nixPath = lib.mkForce [
      "nixpkgs=flake:nixpkgs"
    ];

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";

    };
    optimise.automatic = true;
  };

  nixpkgs.config.allowUnfree = true;

  i18n.defaultLocale = "en_US.UTF-8";
  time.timeZone = "Asia/Kolkata";

  environment.systemPackages = with pkgs; [
    vim
    git
  ];
}
