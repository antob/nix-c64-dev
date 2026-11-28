{ pkgs }:

let
  # The URL is unversioned. The hash breaks when the article is revised.
  vic-article = pkgs.fetchurl {
    url = "https://www.cebix.net/VIC-Article.txt";
    hash = "sha256-7VWLJIBjixU9Dq1HJri2deSguUXyq003wXo9iSzwCCg=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "c64-docs";
  version = "0.2.0";

  src = ../docs/manpages;

  nativeBuildInputs = [ pkgs.installShellFiles ];

  installPhase = ''
    runHook preInstall
    installManPage man99/*
    install -Dm644 ${vic-article} $out/share/c64-docs/vic-article.txt
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "6502 opcode man pages (section 99) and C64 reference texts";
    platforms = platforms.all;
  };
}
