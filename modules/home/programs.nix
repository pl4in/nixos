{ pkgs, ... }: {
  home.packages = with pkgs; [
    file
    (p7zip.override { enableUnfree = true; })
    libreoffice
    android-tools
    umu-launcher
    # (discord.override { withVencord = true; })
    discord
    python314FreeThreading
  ];

  programs = {
    librewolf.enable = true;
    claude-code.enable = true;
  };
}
