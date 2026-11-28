{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "c64ref";
  version = "0-unstable-2026-11-28";

  src = pkgs.fetchFromGitHub {
    owner = "mist64";
    repo = "c64ref";
    rev = "39c611992fcdc249bfeaa65cd45bb414d80b71cd";
    hash = "sha256-uiB6kUfIA5CBPTsQ+3cywQu2ZzLa2encBC53lBDcros=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/c64ref
    cp -r . $out/share/c64ref
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "C64 reference: ROM disassemblies, memory map, KERNAL API, I/O registers, 6502 opcodes";
    homepage = "https://github.com/mist64/c64ref";
    license = licenses.bsd2;
    platforms = platforms.all;
  };
}
