{ inputs, ... }:
{
  flake.modules.nixos.sops = { pkgs, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops = {
      defaultSopsFile = ../../secrets/secrets.yaml;
      # machine key, created by hand with age-keygen; /var survives reboots
      age.keyFile = "/var/lib/sops-nix/key.txt";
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
