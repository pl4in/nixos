{ pkgs, ... }: {
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  # graphical password prompts
  systemd.user.services.polkit-agent = {
    description = "PolicyKit authentication agent";
    wantedBy = [ "niri.service" ];
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  # on by default with programs.niri, pulls in ~650 MB of voices
  services.speechd.enable = false;

  environment.systemPackages = with pkgs; [
    xwayland-satellite
    wl-clipboard
  ];
}
