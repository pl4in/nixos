{ pkgs, ... }: {
  console = {
    font = "ter-132b";
    keyMap = "us";
    packages = with pkgs; [ terminus_font ];
  };

  fonts.packages = with pkgs; [
    noto-fonts
    fira-code
    nerd-fonts.fira-code
  ];
}
