{ pkgs }:

pkgs.buildGoModule (finalAttrs: {
  pname = "png2prg";
  version = "1.12";

  src = pkgs.fetchFromGitHub {
    owner = "staD020";
    repo = "png2prg";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/ZC2ilKLOa90a4iXG3/GsjVNK+iYaipVTpjkpANpr68=";
  };

  vendorHash = "sha256-2WEaEDYR+IsndsN14Zy+7w2OIjWrOSXwzPcwkSttlTw=";

  subPackages = [ "cmd/png2prg" ];
  env.CGO_ENABLED = 0;
  ldflags = [
    "-s"
    "-w"
  ];

  meta = with pkgs.lib; {
    description = "Convert PNG images to C64 Koala, hires, charset and sprite formats";
    homepage = "https://github.com/staD020/png2prg";
    # No licence in the repository.
    license = licenses.unfree;
    mainProgram = "png2prg";
    platforms = platforms.unix;
  };
})
