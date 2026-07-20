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
}
