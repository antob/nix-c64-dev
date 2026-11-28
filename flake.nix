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
        p = self.packages.${system};
      in
      {
        packages = {
          c64-manpages = import ./docs/manpages.nix { inherit pkgs; };
          c64-roms = import ./tools/c64-roms.nix { inherit pkgs; };
          c64ref = import ./tools/c64ref.nix { inherit pkgs; };
          dali = import ./tools/dali.nix { inherit pkgs; };
          exomizer = pkgs.exomizer;
          bitmap2spr = import ./tools/bitmap2spr { inherit pkgs; };
          kickassembler = import ./tools/kickassembler.nix { inherit pkgs; };
          retro-archaeology-skills = import ./tools/retro-archaeology-skills.nix { inherit pkgs; };
          retrodebugger = import ./tools/retrodebugger.nix { inherit pkgs; };
          retrodebugger-devel = import ./tools/retrodebugger-devel.nix { inherit pkgs; };
          # Built from the devel source, which documents the devel-only MCP tools.
          retrodebugger-skill = import ./tools/retrodebugger-skill.nix {
            inherit pkgs;
            retrodebugger = p.retrodebugger-devel;
          };
          spindle = import ./tools/spindle.nix { inherit pkgs; };
        };

        devShells.default = pkgs.mkShell {
          # The python env goes first so it wins over the bare python3 that
          # bitmap2spr propagates.
          packages = [
            p.retro-archaeology-skills.python
            p.bitmap2spr
            p.dali
            p.exomizer
            p.kickassembler
            p.retrodebugger
            p.retrodebugger-devel
            p.spindle
          ]
          ++ (with pkgs; [
            vice
            cc65
            acme
            _64tass
            xa
            cc1541
            sidplayfp
            jre
            just
          ]);

          KICKASSJAR = "${p.kickassembler}/share/java/KickAss.jar";
          C64_ROM_DIR = "${p.c64-roms}";
          C64REF = "${p.c64ref}/share/c64ref";

          shellHook = ''
            export MANPATH="${p.c64-manpages}/share/man:''${MANPATH:-}"
          '';
        };
      }
    );
}
