{ pkgs, retrodebugger }:

let
  # Appended to the upstream skill. Found while testing with pi (see test-project-guide.md).
  notes = pkgs.writeText "retrodebugger-skill-notes.md" ''

    ## Notes for nix-c64-dev projects

    - Steps run asynchronously. `retro_step_instruction` returns `stepped` before the step
      has run, and a step sent while the previous one is still pending is dropped (measured:
      three steps without a pause executed two). Wait about 0.1 s after each step before the
      next step or a read. Treat `retro_step_cycle` and `retro_step_subroutine` the same way.
    - Put dependent calls (step, wait, read; breakpoint, continue, wait, read) in one
      `codemode` script, where each `await` finishes before the next starts. pi runs the
      tool calls of one assistant message in parallel. codemode has no timers; wait with
      `await tools.bash({command: "sleep 0.1"})`:

      ```js
      await tools.mcp__retrodebugger__retro_step_instruction({platform: "c64"});
      await tools.bash({command: "sleep 0.1"});
      const cpu = await tools.mcp__retrodebugger__retro_cpu_status({platform: "c64"});
      ```

    - Addresses are integers: write `0x0837` in code, not `837`.
    - There is no tool to look up labels. Labels loaded by `just debug`
      (`-symbols build/main.vs`) replace operand addresses in `retro_disassemble`. For a
      label's address, grep `build/main.vs` (`al C:0837 .irq`).
    - `retro_machine_state` and the other machine tools need `platform` (`"c64"`).
    - `retro_memory_read` returns base64 in `result.data`.
    - The bridge (`retrodebugger-mcp-live`) connects to the GUI a few seconds after the
      session starts. Until then only `retro_reconnect`, `retro_shutdown` and
      `retro_transport_diagnostics` exist.
  '';
in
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
      cat ${notes}
    } > $dir/SKILL.md

    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Agent skill for the RetroDebugger MCP server";
    inherit (retrodebugger.meta) homepage license;
    platforms = platforms.all;
  };
}
