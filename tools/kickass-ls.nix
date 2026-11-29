{ pkgs }:

pkgs.buildGoModule (finalAttrs: {
  pname = "kickass-ls";
  version = "1.1.1";

  src = pkgs.fetchFromGitHub {
    owner = "cybersorcerer";
    repo = "kickass_ls";
    tag = "v${finalAttrs.version}";
    hash = "sha256-o6+qb8MAIW8IC+ohQI7Wj+S/DJRxH9xGUI/kUbeMiTY=";
  };

  # No dependencies outside the standard library.
  vendorHash = null;

  # kickass_cl/ is a separate module (test client).
  subPackages = [ "." ];
  env.CGO_ENABLED = 0;
  ldflags = [
    "-s"
    "-w"
    "-X main.Version=${finalAttrs.version}"
  ];

  nativeBuildInputs = [ pkgs.makeWrapper ];

  # The server reads its tables from ~/.config/kickass_ls unless --config-dir is given.
  postInstall = ''
    mkdir -p $out/share/kickass_ls
    cp kickass.json mnemonic.json c64memory.json $out/share/kickass_ls/
    mv $out/bin/c64.nvim $out/bin/kickass_ls
    wrapProgram $out/bin/kickass_ls --add-flags "--config-dir $out/share/kickass_ls"
  '';

  meta = with pkgs.lib; {
    description = "Language server for Kick Assembler (diagnostics, hover, formatting)";
    homepage = "https://github.com/cybersorcerer/kickass_ls";
    license = licenses.asl20;
    mainProgram = "kickass_ls";
    platforms = platforms.unix;
  };
})
