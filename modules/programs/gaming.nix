{
  flake.modules.nixos.gaming = {
    programs.gamescope.enable = true;
  };

  flake.modules.homeManager.gaming =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.umu-launcher ];
    };
}
