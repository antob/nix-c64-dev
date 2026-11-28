{ pkgs }:

let
  # These URLs are unversioned. A hash breaks when the document is revised.
  vic-article = pkgs.fetchurl {
    url = "https://www.cebix.net/VIC-Article.txt";
    hash = "sha256-7VWLJIBjixU9Dq1HJri2deSguUXyq003wXo9iSzwCCg=";
  };
  yannes-interview = pkgs.fetchurl {
    url = "http://www.sidmusic.org/sid/yannes.html";
    hash = "sha256-040qeeJcREynBk5lk3IdnRCIMMrlWX92AEPH4Fn1kOo=";
  };
  sid-file-format = pkgs.fetchurl {
    url = "https://www.hvsc.c64.org/download/C64Music/DOCUMENTS/SID_file_format.txt";
    hash = "sha256-FT4U/vN7TlQYlCWzw1sDUUBTKpelVKU2I4/UzwoaRuc=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "c64-docs";
  version = "0.3.0";

  src = ../docs/manpages;

  nativeBuildInputs = [
    pkgs.installShellFiles
    pkgs.w3m
  ];

  installPhase = ''
    runHook preInstall
    installManPage man99/*
    d=$out/share/c64-docs
    install -Dm644 ${vic-article} $d/vic-article.txt
    w3m -dump -T text/html -cols 80 ${yannes-interview} > $d/sid-yannes-interview.txt
    tr -d '\r' < ${sid-file-format} > $d/sid-file-format.txt
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "6502 opcode man pages (section 99) and C64 reference texts";
    platforms = platforms.all;
  };
}
