{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "regenerator2000-skills";
  version = "0-unstable-2026-11-14";

  src = pkgs.fetchFromGitHub {
    owner = "ricardoquesada";
    repo = "regenerator2000-template";
    rev = "27d551c6da1ec60aab91a1c70c8049afcb8a9942";
    hash = "sha256-Z9aeW3RuajRYXKL+djZI0VRnHhtFDy2hInX8SR9uGug=";
  };

  dontConfigure = true;
  dontBuild = true;

  # r2000-analyze-program delegates to the subagent defined in agents/.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r .agent/skills $out/skills
    cp -r .agent/agents $out/agents
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Agent skills for the Regenerator 2000 MCP server";
    homepage = "https://github.com/ricardoquesada/regenerator2000-template";
    platforms = platforms.all;
  };
}
