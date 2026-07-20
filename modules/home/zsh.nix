{ lib, pkgs, ... }: {
  programs.zsh = {
    enable = true;
    enableCompletion = true;

    history = {
      append = true;
      extended = true;
      ignoreDups = true;
    };

    shellAliases = {
      "shutdown" = "shutdown now";
      "@" = "history";
      "cat" = "bat";
      "ff" = "fastfetch";
      "nrs" = "nixos-rebuild switch --sudo";
      "nrb" = "nixos-rebuild boot --sudo";
    };

    historySubstringSearch = {
      enable = true;
      searchDownKey = [
        "^[[B"
        "^[OB"
      ];
      searchUpKey = [
        "^[[A"
        "^[OA"
      ];
    };

    plugins = [
      {
        name = "typewritten";
        src = pkgs.fetchFromGitHub {
          owner = "reobin";
          repo = "typewritten";
          rev = "master";
          sha256 = "sha256-KoKBJahmj5p4dx3sIJMpOcIx7iuxO5EkSqD1+1w6IBY=";
        };
      }
      {
        name = "ez-compinit";
        src = pkgs.fetchFromGitHub {
          owner = "mattmc3";
          repo = "ez-compinit";
          rev = "master";
          sha256 = "sha256-j/HF2hwBHvNNQpXSyEswCLZIPk8Ee+goB8fC3FALqgo=";
        };
      }
    ];

    completionInit = ''
      autoload -U promptinit; promptinit
      zstyle ':plugin:ez-compinit' 'compstyle' 'ohmy'
    '';

    initContent = lib.mkOrder 1000 ''
      HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
      HISTORY_SUBSTRING_SEARCH_PREFIXED=1
      HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND=
      HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND=

      eval "$(dircolors -b)"
      zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"
    '';
  };

  programs.eza = {
    enable = true;
    enableZshIntegration = true;
    git = true;
    icons = "auto";
  };

  programs.bat.enable = true;
}
