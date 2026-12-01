{ vars, ... }: {
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = vars.user.fullname;
        email = vars.user.email;
      };
      init.defaultBranch = "main";
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = false;
    settings = {
      git_protocol = "ssh";
      aliases.co = "pr checkout";
    };
  };
}
