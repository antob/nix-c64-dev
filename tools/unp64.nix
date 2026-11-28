{ pkgs }:

pkgs.stdenv.mkDerivation {
  pname = "unp64";
  version = "2.43";

  src = pkgs.fetchFromGitHub {
    owner = "ricardoquesada";
    repo = "unp64";
    tag = "v2.43-2026.11.18";
    hash = "sha256-ebEvu/SJf1SQdlwii1bW6K48nEjikySscZrBnPrd7h0=";
  };

  # The message is already formatted; nixpkgs builds with -Werror=format-security.
  postPatch = ''
    substituteInPlace src/log.c --replace-fail 'fprintf(out, log);' 'fputs(log, out);'
  '';

  enableParallelBuilding = true;
  makeFlags = [
    "-C"
    "src"
    "CFG=Release"
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 src/Release/unp64 $out/bin/unp64
    install -Dm644 unp64.txt $out/share/doc/unp64/unp64.txt
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Generic C64 executable unpacker by iAN CooG";
    homepage = "https://github.com/ricardoquesada/unp64";
    # No licence in the repository or the upstream distribution.
    license = licenses.unfree;
    mainProgram = "unp64";
    platforms = platforms.unix;
  };
}
