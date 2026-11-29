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
        # nixpkgs marks exomizer as unfree. unp64 and png2prg have no licence upstream.
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfreePredicate =
            pkg:
            builtins.elem (nixpkgs.lib.getName pkg) [
              "exomizer"
              "png2prg"
              "unp64"
            ];
        };
        p = self.packages.${system};
      in
      {
        packages = {
          c64-dev-sync = import ./tools/c64-dev-sync.nix {
            inherit pkgs;
            template = ./templates/default;
          };
          c64-dev-skills = import ./tools/c64-dev-skills.nix { inherit pkgs; };
          c64-docs = import ./tools/c64-docs.nix { inherit pkgs; };
          c64-kb = import ./tools/c64-kb.nix { inherit pkgs; };
          c64-roms = import ./tools/c64-roms.nix { inherit pkgs; };
          c64ref = import ./tools/c64ref.nix { inherit pkgs; };
          dali = import ./tools/dali.nix { inherit pkgs; };
          exomizer = pkgs.exomizer;
          bitmap2spr = import ./tools/bitmap2spr { inherit pkgs; };
          kickassembler = import ./tools/kickassembler.nix { inherit pkgs; };
          kickass-ls = import ./tools/kickass-ls.nix { inherit pkgs; };
          png2prg = import ./tools/png2prg.nix { inherit pkgs; };
          regenerator2000 = import ./tools/regenerator2000.nix { inherit pkgs; };
          regenerator2000-skills = import ./tools/regenerator2000-skills.nix { inherit pkgs; };
          retro-archaeology-skills = import ./tools/retro-archaeology-skills.nix { inherit pkgs; };
          retrodebugger = import ./tools/retrodebugger.nix { inherit pkgs; };
          retrodebugger-mcp-live = import ./tools/retrodebugger-mcp-live.nix {
            inherit pkgs;
            inherit (p) retrodebugger;
          };
          retrodebugger-skill = import ./tools/retrodebugger-skill.nix {
            inherit pkgs;
            inherit (p) retrodebugger;
          };
          spindle = import ./tools/spindle.nix { inherit pkgs; };
          unp64 = import ./tools/unp64.nix { inherit pkgs; };
          vice-mcp = import ./tools/vice-mcp.nix { inherit pkgs; };
        };

        devShells.default = pkgs.mkShell {
          # The python env goes first so it wins over the bare python3 that
          # bitmap2spr propagates.
          packages = [
            p.retro-archaeology-skills.python
            p.c64-dev-sync
            p.bitmap2spr
            p.dali
            p.exomizer
            p.kickassembler
            p.kickass-ls
            p.png2prg
            p.regenerator2000
            p.retrodebugger
            p.retrodebugger-mcp-live
            p.spindle
            p.unp64
            p.vice-mcp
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

          KICKASS_JAR = p.kickassembler.jar;
          C64_ROM_DIR = "${p.c64-roms}";
          C64REF = "${p.c64ref}/share/c64ref";
          C64_DOCS = "${p.c64-docs}/share/c64-docs";
          C64_KB = "${p.c64-kb}/share/c64-kb";
          PI_AUTOMODE_SETTINGS_JSON = import ./tools/automode-rules.nix;
          KICKASS_LS_CONFIG_DIR = "${p.kickass-ls}/share/kickass_ls";

          # Projects from the template reference the skills through .c64-dev/
          # (see .pi/settings.json). Store paths change on update, so the links are
          # refreshed on every shell entry.
          shellHook = ''
            export MANPATH="${p.c64-docs}/share/man:''${MANPATH:-}"
            if [ -f .pi/settings.json ]; then
              mkdir -p .c64-dev
              ln -sfn ${p.c64-dev-skills}/skills .c64-dev/c64-dev-skills
              ln -sfn ${p.retro-archaeology-skills} .c64-dev/retro-archaeology-skills
              ln -sfn ${p.retrodebugger-skill}/share/retrodebugger/skills .c64-dev/retrodebugger-skills
              ln -sfn ${p.regenerator2000-skills}/skills .c64-dev/regenerator2000-skills
              ln -sfn ${p.c64ref}/share/c64ref .c64-dev/c64ref
              ln -sfn ${p.c64-docs}/share/c64-docs .c64-dev/docs
              ln -sfn ${p.c64-kb}/share/c64-kb .c64-dev/c64-kb
            fi
          '';
        };
      }
    )
    // {
      templates.default = {
        path = ./templates/default;
        description = "C64 project with KickAssembler, emulators, MCP servers and agent skills";
        welcomeText = ''
          Run `direnv allow` (or `nix develop`), then `just build` and `just run`.
          See AGENTS.md for the agent workflow.
        '';
      };
    };
}
