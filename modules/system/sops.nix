{ inputs, ... }:
{
  flake.modules.nixos.sops = { pkgs, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops = {
      defaultSopsFile = ../../secrets/secrets.yaml;
      # read from /persist directly so decryption doesn't wait on a bind mount
      age.keyFile = "/persist/var/lib/sops-nix/key.txt";
    };

    environment.systemPackages = with pkgs; [
      sops
      age
    ];
  };

  flake.modules.homeManager.sops = {
    # sops opens decrypted secrets in $EDITOR; keep nvim from leaving copies in
    # swap (-n), shada registers (-i NONE) or persistent undo files
    home.sessionVariables.SOPS_EDITOR = "nvim -n -i NONE -c 'set noundofile'";
  };
}
