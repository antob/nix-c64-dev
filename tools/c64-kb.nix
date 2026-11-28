{ pkgs }:

pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "c64-kb";
  version = "0.30.0";

  src = pkgs.fetchFromGitHub {
    owner = "bdgscotland";
    repo = "c64-kb";
    tag = "v${finalAttrs.version}";
    hash = "sha256-py+/H9OYwyBemPpX/PiwvCPMX4YSIr0skV31eGcYt3U=";
  };

  dontConfigure = true;
  dontBuild = true;

  # Only the docs, for grep. The upstream MCP server needs Docker, Qdrant and Ollama.
  # superpowers/ holds the project's own plans and specs.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/c64-kb
    cp -r docs/. $out/share/c64-kb/
    rm -r $out/share/c64-kb/superpowers
    find $out/share/c64-kb -name '*.png' -delete
    find $out/share/c64-kb -type d -empty -delete
    install -Dm644 LICENSE $out/share/doc/c64-kb/LICENSE
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "C64 knowledge base for coding agents: hardware, pitfalls, techniques, recipes (docs only)";
    homepage = "https://github.com/bdgscotland/c64-kb";
    license = licenses.bsd3;
    platforms = platforms.all;
  };
})
