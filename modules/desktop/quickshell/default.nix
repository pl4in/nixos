{
  flake.modules.homeManager.quickshell =
    {
      config,
      lib,
      pkgs,
      palette,
      osConfig,
      ...
    }:

    let
      quickshell = config.programs.quickshell.package;
      quickshellConfig = pkgs.callPackage ./_package.nix {
        inherit palette quickshell;
        howdy = osConfig.services.howdy.package;
      };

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

      # the launcher stays resident so it opens instantly; niri's Mod+D toggles
      # it by touching this file, the bar's logo over IPC
      # the bar is also the notification daemon; which apps may show is
      # decided at runtime, in the state file it creates here
      systemd.user.services.quickshell-bar = lib.recursiveUpdate (resident "quickshell bar" "bar") {
        Service.ExecStartPre = "${lib.getExe' pkgs.coreutils "touch"} %S/quickshell-notifications.json";
      };
      systemd.user.services.quickshell-launcher =
        lib.recursiveUpdate (resident "quickshell app launcher" "launcher")
          {
            # the launcher can only watch a file that exists
            Service.ExecStartPre = "${lib.getExe' pkgs.coreutils "touch"} %t/quickshell-launcher-toggle";
          };
    };
}
