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
        # nixpkgs marks exomizer as unfree.
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "exomizer" ];
        };
      in
      {
        packages = {
          c64-manpages = import ./docs/manpages.nix { inherit pkgs; };
          dali = import ./tools/dali.nix { inherit pkgs; };
          exomizer = pkgs.exomizer;
          bitmap2spr = import ./tools/bitmap2spr { inherit pkgs; };
          kickassembler = import ./tools/kickassembler.nix { inherit pkgs; };
          retrodebugger = import ./tools/retrodebugger.nix { inherit pkgs; };
          spindle = import ./tools/spindle.nix { inherit pkgs; };
        };
      }
    );
}
