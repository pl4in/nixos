{
  flake.modules.nixos.zsh = {
    programs.zsh = {
      enable = true;
      enableGlobalCompInit = false;
      # home-manager's .zshrc sets the prompt and LS_COLORS itself
      promptInit = "";
      enableLsColors = false;
    };
  };

  flake.modules.homeManager.zsh = { lib, pkgs, ... }: {
    programs.zsh = {
      enable = true;
      enableCompletion = true;
      setOptions = [
        "EXTENDED_GLOB"
        "AUTO_PUSHD"
        "PUSHD_IGNORE_DUPS"
        "PUSHD_SILENT"
        "PUSHD_MINUS"
      ];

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
        "nrs" = "nh os switch";
        "nrb" = "nh os boot";
        # replace the tty's shell, so niri exiting or crashing (even while
        # locked) ends the login instead of landing in an authenticated shell
        "niri-session" = "exec niri-session";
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
            rev = "06f8575e24792b2a9cd9539e39b537801ec1b4c0";
            sha256 = "sha256-KoKBJahmj5p4dx3sIJMpOcIx7iuxO5EkSqD1+1w6IBY=";
          };
        }
        {
          name = "ez-compinit";
          src = pkgs.fetchFromGitHub {
            owner = "mattmc3";
            repo = "ez-compinit";
            rev = "5c9b6da88a463573e26e6846ff164026640ef2f6";
            sha256 = "sha256-j/HF2hwBHvNNQpXSyEswCLZIPk8Ee+goB8fC3FALqgo=";
          };
        }
      ];

      siteFunctions = {
        btc = ''
          local cache_file="$HOME/.cache/btc_last_device"

          if [[ -n "$1" ]]; then
            rfkill unblock bluetooth && sleep 1
            if bluetoothctl connect "$1"; then
              mkdir -p "$HOME/.cache"
              echo "$1" > "$cache_file"
            fi
          else
            if [[ -f "$cache_file" ]]; then
              local last_device
              last_device=$(<"$cache_file")
              echo "Connecting to last device: $last_device"
              rfkill unblock bluetooth && sleep 1
              bluetoothctl connect "$last_device"
            else
              echo "No connected device stored. Showing paired devices:"
              bluetoothctl devices
            fi
          fi
        '';

        btd = ''
          bluetoothctl devices Connected |
            awk '{print $2}' |
            while read -r dev; do
              bluetoothctl disconnect "$dev"
            done

          rfkill block bluetooth
        '';

        bti = ''
          if [[ -n "$1" ]]; then
            bluetoothctl info "$1"
          else
            bluetoothctl devices Connected |
              awk '{print $2}' |
              head -n1 |
              xargs -r bluetoothctl info
          fi
        '';

        _bt_devices = ''
          compadd $(bluetoothctl devices | awk '{print $2}')
        '';
      };

      completionInit = ''
        autoload -U promptinit; promptinit
        zstyle ':plugin:ez-compinit' 'compstyle' 'ohmy'
        # skip compaudit unless the dump is over 20h old; new completions
        # need `run-compinit -f` to show up sooner
        zstyle ':plugin:ez-compinit' 'use-cache' yes
      '';

      initContent = lib.mkOrder 1000 ''
        HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
        HISTORY_SUBSTRING_SEARCH_PREFIXED=1
        HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND=
        HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND=

        eval "$(dircolors -b)"
        zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"

        compdef _bt_devices btc bti
      '';
    };

    programs.eza = {
      enable = true;
      enableZshIntegration = true;
      git = true;
      icons = "auto";
    };

    programs.bat.enable = true;
  };
}
