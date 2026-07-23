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
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:sodiboo/niri-flake";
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
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      lanzaboote,
      stylix,
      niri,
      nixvim,
      nix-index-database,
      disko,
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
          stylix.nixosModules.stylix
          niri.nixosModules.niri
          disko.nixosModules.disko

          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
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
