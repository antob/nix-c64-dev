{ pkgs }:

# barryw/vice-mcp: VICE with a built-in MCP server (streamable HTTP, default
# http://127.0.0.1:6520/mcp, started with -mcpserver). Binaries get a -mcp
# suffix so the stock vice package can sit next to it.
pkgs.vice.overrideAttrs (old: {
  pname = "vice-mcp";
  version = "4.0.0";

  src = pkgs.fetchFromGitHub {
    owner = "barryw";
    repo = "vice-mcp";
    tag = "v4.0.0";
    hash = "sha256-KznPZOeLnTiAkA+czv+zTMbhXkVIChzjgVKdnONl3V4=";
  };
  sourceRoot = "source/vice";

  buildInputs = old.buildInputs ++ [ pkgs.libmicrohttpd ];

  # One UI per build; nixpkgs vice also passes --enable-sdl2ui.
  configureFlags = (pkgs.lib.remove "--enable-sdl2ui" old.configureFlags) ++ [
    "--enable-mcp-server"
  ];

  postInstall = old.postInstall + ''
    for f in $out/bin/*; do
      if [ -L "$f" ]; then
        ln -s "$(basename "$(readlink "$f")")-mcp" "$f-mcp"
        rm "$f"
      else
        mv "$f" "$f-mcp"
      fi
    done
  '';

  meta = old.meta // {
    description = "VICE with a built-in MCP server";
    homepage = "https://github.com/barryw/vice-mcp";
    mainProgram = "x64sc-mcp";
  };
})
