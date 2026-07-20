{ pkgs, ... }:

{
  xdg.configFile."quickshell".source =
    pkgs.callPackage ./package.nix {};
}
