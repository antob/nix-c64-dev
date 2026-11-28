{ pkgs, retrodebugger-devel }:

# The --mcp-live bridge needs no settings but writes ~/.RetroDebugger on start, which can
# clobber settings of a running GUI. Give it a throwaway HOME.
pkgs.writeShellApplication {
  name = "retrodebugger-mcp-live";
  text = ''
    home="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/retrodebugger-mcp-live"
    mkdir -p "$home"
    HOME="$home" exec ${retrodebugger-devel}/bin/retrodebugger-devel --mcp-live "$@"
  '';
}
