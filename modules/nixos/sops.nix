{ pkgs, ... }: {
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    # machine key, created by hand with age-keygen; /var survives reboots
    age.keyFile = "/var/lib/sops-nix/key.txt";
  };

  environment.systemPackages = with pkgs; [
    sops
    age
  ];
}
