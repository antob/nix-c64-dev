{
  description = "C64 project";

  inputs.c64-dev.url = "github:antob/nix-c64-dev";

  outputs =
    { c64-dev, ... }:
    {
      # For project-specific tools, use a mkShell with
      # inputsFrom = [ c64-dev.devShells.${system}.default ] and extra packages
      # from c64-dev.inputs.nixpkgs.
      devShells = c64-dev.devShells;
    };
}
