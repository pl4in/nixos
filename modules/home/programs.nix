{ pkgs, lib, ... }: {
  home.packages = with pkgs; [
    file
    (p7zip.override { enableUnfree = true; })
    libreoffice
    android-tools
    umu-launcher
    # (discord.override { withVencord = true; })
    discord
    python314FreeThreading
    # agent-browser drives nixpkgs Chromium instead of downloading Chrome for Testing
    (symlinkJoin {
      name = "agent-browser";
      paths = [ agent-browser ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/agent-browser \
          --set-default AGENT_BROWSER_EXECUTABLE_PATH ${lib.getExe chromium}
      '';
    })
  ];

  programs = {
    librewolf.enable = true;
    claude-code.enable = true;
    gh = {
      gitCredentialHelper.enable = false;
      enable = true;
      settings = {
        git_protocol = "ssh";
        aliases.co = "pr checkout";
      };
    };
  };
}
