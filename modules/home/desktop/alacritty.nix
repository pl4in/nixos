{ lib, ... }: {
  programs.alacritty = {
    enable = true;
    settings = {
      font = {
        size = lib.mkForce 20;
        offset = {
          x = 0;
          y = 0;
        };
      };

      window = {
        dynamic_padding = true;

        padding = {
          x = 0;
          y = 0;
        };
      };
    };
  };
}
