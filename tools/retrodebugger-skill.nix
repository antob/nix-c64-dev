{ pkgs, retrodebugger }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "retrodebugger-skill";
  inherit (retrodebugger) version src;

  dontConfigure = true;
  dontBuild = true;

  # Upstream's skill file has no frontmatter. The other docs/mcp/*.md files are
  # linked from it by relative path, so they stay next to SKILL.md.
  installPhase = ''
    runHook preInstall

    dir=$out/share/retrodebugger/skills/retrodebugger-mcp
    mkdir -p $dir
    cp docs/mcp/*.md $dir/
    rm $dir/retrodebugger-mcp-skill.md

    {
      echo '---'
      echo 'name: retrodebugger-mcp'
      echo 'description: Use the RetroDebugger MCP server (retro_* tools) to debug C64 programs live. Pause, step, breakpoints, memory read/write/search, disassembly, code map, screenshots, input, snapshots.'
      echo '---'
      echo
      cat docs/mcp/retrodebugger-mcp-skill.md
    } > $dir/SKILL.md

    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Agent skill for the RetroDebugger MCP server";
    inherit (retrodebugger.meta) homepage license;
    platforms = platforms.all;
  };
}
