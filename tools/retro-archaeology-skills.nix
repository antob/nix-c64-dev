{ pkgs }:

let
  # chiptunesak (used by one music-extraction example) is not in nixpkgs.
  python = pkgs.python3.withPackages (
    ps: with ps; [
      pillow
      mido
      py65
    ]
  );
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "retro-archaeology-skills";
  version = "0-unstable-2026-11-22";

  src = pkgs.fetchFromGitHub {
    owner = "c64cryptoboy";
    repo = "retro-archaeology-skills";
    rev = "d54422f598938166d5771ac283c8177b3b354f24";
    hash = "sha256-kzjVfqewLwWfojZ6zFrdkrEQAJZ4NVf+bs3PmB3hbsY=";
  };

  buildInputs = [ python ];

  dontConfigure = true;
  dontBuild = true;

  # Skills reference shared/6502/ by relative path, so the tree stays intact.
  # Upstream scripts have shebangs but no exec bit, so patchShebangs would skip them.
  installPhase = ''
    runHook preInstall
    cp -r . $out
    find $out -name '*.py' -print0 | while IFS= read -r -d ''' f; do
      if [[ "$(head -c2 "$f")" == "#!" ]]; then chmod +x "$f"; fi
    done
    runHook postInstall
  '';

  passthru = { inherit python; };

  meta = with pkgs.lib; {
    description = "Agent skills for reverse engineering 6502 and C64 software";
    homepage = "https://github.com/c64cryptoboy/retro-archaeology-skills";
    license = licenses.mit;
    platforms = platforms.all;
  };
}
