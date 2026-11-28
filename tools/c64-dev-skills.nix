{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "c64-dev-skills";
  version = "0.1.0";

  src = ../skills;

  buildInputs = [ pkgs.python3 ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r . $out/skills
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Agent skills for C64 development with this flake's tools and emulators";
    platforms = platforms.all;
  };
}
