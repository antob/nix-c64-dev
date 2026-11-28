{
  description = "Some C64 development tools in a Nix flake";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";
    utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      utils,
    }:
    utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        packages = {
          c64-manpages = import ./docs/manpages.nix { inherit pkgs; };
          dali = import ./tools/dali.nix { inherit pkgs; };
          exomizer = import ./tools/exomizer.nix { inherit pkgs; };
          bitmap2spr = import ./tools/bitmap2spr { inherit pkgs; };
          kickassembler = import ./tools/kickassembler.nix { inherit pkgs; };
          retrodebugger = import ./tools/retrodebugger.nix { inherit pkgs; };
          spindle = import ./tools/spindle.nix { inherit pkgs; };
        };
      }
    );
}
