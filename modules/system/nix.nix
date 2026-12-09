{ config, ... }:
let
  inherit (config.my) user;
in
{
  flake.modules.nixos.nix =
    { lib, ... }:
    {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];

          nix-path = lib.mkForce [
            "nixpkgs=flake:nixpkgs"
          ];
        };

        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 7d";

        };
        optimise.automatic = true;
      };

      nixpkgs.config.allowUnfree = true;

      # nh wraps nixos-rebuild with a build progress view and a package diff;
      # cleaning stays with nix.gc, since nh clean drops direnv gcroots by default
      programs.nh = {
        enable = true;
        flake = "/home/${user.username}/nixos";
      };
    };
}
