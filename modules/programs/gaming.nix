{
  flake.modules.nixos.gaming = {
    programs.gamescope.enable = true;
  };

  flake.modules.homeManager.gaming =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        umu-launcher
        mangohud
      ];
    };
}
