{
  flake.modules.nixos.nix-ld = { options, pkgs, ... }: {
    programs.nix-ld = {
      enable = true;
      libraries =
        options.programs.nix-ld.libraries.default
        ++ (with pkgs; [
          level-zero
          intel-compute-runtime
        ]);
    };
  };
}
