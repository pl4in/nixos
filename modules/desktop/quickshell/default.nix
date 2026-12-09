{
  flake.modules.homeManager.quickshell =
    {
      config,
      lib,
      pkgs,
      palette,
      ...
    }:

    let
      quickshell = config.programs.quickshell.package;
      quickshellConfig = pkgs.callPackage ./_package.nix { inherit palette quickshell; };

      # a resident quickshell config, started with the graphical session
      resident = description: name: {
        Unit = {
          Description = description;
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
          # a running quickshell doesn't notice the config symlink moving to a
          # new store path, so restart it whenever the config changes
          X-Restart-Triggers = [ "${quickshellConfig}" ];
        };
        Service = {
          ExecStart = "${lib.getExe quickshell} -c ${name}";
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    in
    {
      xdg.configFile."quickshell".source = quickshellConfig;

      # The bar, and the app launcher (kept resident so it opens instantly;
      # Mod+D in niri.nix and the bar's logo toggle it over IPC).
      systemd.user.services.quickshell-bar = resident "quickshell bar" "bar";
      systemd.user.services.quickshell-launcher = resident "quickshell app launcher" "launcher";
    };
}
