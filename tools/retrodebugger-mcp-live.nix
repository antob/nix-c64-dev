{ pkgs, retrodebugger-devel }:

# The --mcp-live bridge needs no settings, but writes the settings folder on start (which
# can clobber those of a running GUI) and a log file per run. MT_SETTINGS_DIR is
# MTEngineSDL's settings folder override; logs go to $XDG_CACHE_HOME/MTEngine.
pkgs.writeShellApplication {
  name = "retrodebugger-mcp-live";
  text = ''
    dir="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/retrodebugger-mcp-live"
    mkdir -p "$dir/settings" "$dir/cache"
    MT_SETTINGS_DIR="$dir/settings" XDG_CACHE_HOME="$dir/cache" \
      exec ${retrodebugger-devel}/bin/retrodebugger-devel --mcp-live "$@"
  '';
}
