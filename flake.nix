{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixvim.url = "github:nix-community/nixvim";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      lanzaboote,
      nixvim,
      nix-index-database,
      disko,
      sops-nix,
      ...
    }:
    let
      vars = import ./vars.nix;
    in
    {
      nixosConfigurations.cypher = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";

        specialArgs = { inherit inputs vars; };

        modules = [
          ./hosts/cypher
          ./modules/nixos

          home-manager.nixosModules.home-manager
          lanzaboote.nixosModules.lanzaboote
          disko.nixosModules.disko
          sops-nix.nixosModules.sops

          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "bak";
            home-manager.extraSpecialArgs = { inherit inputs vars; };

            home-manager.users.${vars.user.username}.imports = [
              nixvim.homeModules.nixvim
              nix-index-database.homeModules.default

              ./modules/home
            ];
          }
        ];
      };
    };
}
