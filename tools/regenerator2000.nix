{ pkgs }:

pkgs.rustPlatform.buildRustPackage (finalAttrs: {
  pname = "regenerator2000";
  version = "1.0.0-beta0";

  src = pkgs.fetchFromGitHub {
    owner = "ricardoquesada";
    repo = "regenerator2000";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/XAHgpj41+bnu7Q1OafgmxZWun0QsmcsJX03ZqSaCaM=";
  };

  cargoHash = "sha256-QwHt3ipt7My1moXtsveOBJsxRSBQcqj21N1xoVozAhk=";

  meta = with pkgs.lib; {
    description = "Interactive 6502 disassembler for Commodore 8-bit computers, with an MCP server";
    homepage = "https://regenerator2000.readthedocs.io/";
    license = with licenses; [
      mit
      asl20
    ];
    mainProgram = "regenerator2000";
    platforms = platforms.unix;
  };
})
