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

  flake.modules.homeManager.zsh =
    {
      config,
      lib,
      pkgs,
      palette,
      ...
    }:
    let
      p = palette;
      # "#b4befe" -> "180;190;254", for 24-bit escape sequences
      rgb =
        c:
        lib.concatMapStringsSep ";" (i: toString (lib.fromHexString (lib.substring i 2 c))) [
          1
          3
          5
        ];

      # vivid's Catppuccin Mocha with directories in the accent, as the prompt
      lsColors = pkgs.runCommand "ls-colors" { } ''
        sed '/^  directory:/{n;s/foreground: blue/foreground: ${p.accentName}/}' \
          ${pkgs.vivid.src}/themes/catppuccin-mocha.yml > theme.yml
        ${lib.getExe pkgs.vivid} generate ./theme.yml > $out
      '';
    in
    {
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
            src = pkgs.applyPatches {
              name = "typewritten";
              src = pkgs.fetchFromGitHub {
                owner = "reobin";
                repo = "typewritten";
                rev = "06f8575e24792b2a9cd9539e39b537801ec1b4c0";
                sha256 = "sha256-KoKBJahmj5p4dx3sIJMpOcIx7iuxO5EkSqD1+1w6IBY=";
              };
              # it splits the colour settings with an echo | tr fork per entry,
              # over half of shell startup; zsh's (s) flag does it in-process
              postPatch = ''
                substituteInPlace lib/colors.zsh \
                  --replace-fail '$(echo $TYPEWRITTEN_COLOR_MAPPINGS | tr ";" "\n")' "$"'{(s:;:)TYPEWRITTEN_COLOR_MAPPINGS}' \
                  --replace-fail '$(echo $TYPEWRITTEN_COLORS | tr ";" "\n")' "$"'{(s:;:)TYPEWRITTEN_COLORS}' \
                  --replace-fail '$(echo $tw_value | tr ":" "\n")' "$"'{(s.:.)tw_value}'
                substituteInPlace typewritten.zsh --replace-fail '$(id -u)' '$UID'
              '';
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

        # the VT draws only its 16 palette colours (zsh drops 256-colour and hex
        # ones there) and its font has no ❯ or icons; typewritten reads these
        # when sourced, so this goes ahead of the plugins
        initContent = lib.mkMerge [
          (lib.mkOrder 500 ''
            if [[ $TERM == linux ]]; then
              TYPEWRITTEN_SYMBOL='>'
              TYPEWRITTEN_COLOR_MAPPINGS='primary:blue;secondary:blue;accent:white;notice:yellow;info_positive:green;info_negative:red;info_neutral_1:yellow;info_neutral_2:magenta;info_special:cyan'
              TYPEWRITTEN_COLORS='git_branch:white'
              export BAT_THEME=ansi
            fi
          '')
          (lib.mkOrder 1000 ''
            HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
            HISTORY_SUBSTRING_SEARCH_PREFIXED=1
            HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND=
            HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND=

            # the selected completion in the accent, like the launcher's selection
            if [[ $TERM == linux ]]; then
              # eza and ls fall back to their own 16-colour themes
              unset LS_COLORS
              zstyle ':completion:*' list-colors "" "ma=44;30"
            else
              export LS_COLORS="$(<${lsColors})"
              zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}" "ma=48;2;${rgb p.accent};38;2;${rgb p.base}"
            fi

            compdef _bt_devices btc bti
          '')
          # after home-manager's aliases
          (lib.mkOrder 1500 ''
            if [[ $TERM == linux ]]; then alias eza='eza --git'; fi
          '')
        ];
      };

      programs.eza = {
        enable = true;
        enableZshIntegration = true;
        git = true;
        icons = "auto";
      };

      programs.bat = {
        enable = true;
        config.theme = "catppuccin-mocha";
        themes.catppuccin-mocha = {
          src = pkgs.catppuccin.override {
            themeList = [ "bat" ];
            variant = "mocha";
          };
          file = "bat/Catppuccin Mocha.tmTheme";
        };
      };

      home.sessionVariables = {
        # man pages through bat, in the same theme; col strips the overstrike
        # bold/underline that bat would otherwise show as raw characters
        MANPAGER = "sh -c '${lib.getExe' pkgs.util-linux "col"} -bx | ${lib.getExe config.programs.bat.package} -l man -p'";
        MANROFFOPT = "-c";

        # typewritten's colours: the directory and prompt symbol in the accent,
        # connectors dimmed, git states in the palette's meanings
        TYPEWRITTEN_COLOR_MAPPINGS = lib.concatStringsSep ";" [
          "primary:${p.accent}"
          "secondary:${p.accent}"
          "accent:${p.overlay1}"
          "notice:${p.peach}"
          "info_positive:${p.green}"
          "info_negative:${p.red}"
          "info_neutral_1:${p.yellow}"
          "info_neutral_2:${p.blue}"
          "info_special:${p.teal}"
        ];
        # the branch shares primary with the directory; quieter on its own
        TYPEWRITTEN_COLORS = "git_branch:${p.subtext0}";
      };
    };
}
