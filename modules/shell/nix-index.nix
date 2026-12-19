{ inputs, ... }:
{
  flake.modules.homeManager.nix-index =
    { pkgs, ... }:
    let
      db = inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-database;

      # every command name in nixpkgs, one per line; nix-locate takes ~1.5s,
      # too slow to run on each tab
      commands = pkgs.runCommand "comma-commands" { nativeBuildInputs = [ pkgs.nix-index ]; } ''
        mkdir db && ln -s ${db} db/files
        nix-locate -d db --at-root --type x --type s --regex '/bin/[^/]+$' \
          | sed 's|.*/||; /^\./d' | sort -u > $out
      '';
    in
    {
      imports = [ inputs.nix-index-database.homeModules.default ];

      programs = {
        nix-index-database.comma.enable = true;
        nix-index.enableZshIntegration = false;

        # comma's own _comma covers only its flags, as `comma`; this completes
        # the command from nixpkgs' names, then its arguments as after sudo;
        # one comma has yet to fetch has no completion, so those fall back to files
        zsh.siteFunctions._comma_nixpkgs = ''
          if (( CURRENT == 2 )); then
            (( $+_comma_names )) || _comma_names=(''${(f)"$(<${commands})"})
            _wanted commands expl command compadd -a _comma_names
          else
            shift words
            (( CURRENT-- ))
            _normal
          fi
        '';
        zsh.initContent = "compdef _comma_nixpkgs ,";
      };
    };
}
