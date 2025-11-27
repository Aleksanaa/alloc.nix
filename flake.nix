{
  description = "A function for allocating intervals to dynamic blocks";

  inputs = {
    nixpkgs-lib.url = "github:nix-community/nixpkgs.lib";
  };

  outputs =
    { self, nixpkgs-lib }:
    {
      lib = {
        alloc = import ./default.nix { lib = nixpkgs-lib; };
      };

      nixosModules = rec {
        alloc = ./module.nix;
        default = alloc;
      };
    };
}
