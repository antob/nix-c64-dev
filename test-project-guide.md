# Test project: agent-built intro

Status (2026-11-29): phases A to E passed (E with findings), bridge CPU fixed. phase E re-run with KickAssembler export passed. phase F passed. Afterwards checklist done (see below). Next: decide on the skill discovery fix, then cp40y. A new
session starts at "Resume here" below.

Goal: exercise the whole setup on a fresh project before converting cp40y. Work through
the phases in order and note results under each one.

The project is a small original intro: raster bars, a sprite moving on a sine path, a line
of text, and a short SID sound. The agent writes the code; you start the emulators, run
pi, paste the prompts and check the results.

## Resume here

Project under test: `~/Projects/C64/agent-test` (made with
`nix flake init -t github:antob/nix-c64-dev`, input `github:antob/nix-c64-dev`, so
nix-c64-dev changes reach it only after a push plus `nix flake update c64-dev` and
`direnv reload` there). Its `src/main.asm` holds the phase B raster bars (agent edits on top
of the "Template baseline" commit).

pi-automode: the user added global allow rules (in
`~/.pi/agent/extensions/pi-automode/config.json`) for the read-only and the emulator
control tools of the vice and retrodebugger MCP servers. Remaining classifier calls are
mostly the `codemode` wrapper itself.

Next step: phase E (phase D is done; its prerequisites below were already carried out). Before a new session, in agent-test: `nix flake update c64-dev`, `direnv reload`,
quit the old pi session (its bridge is the old, heavy build) and close RetroDebugger and
VICE, then start the emulators again with `just debug` / `just vice-mcp`. They now detach
and log to `build/retrodebugger.log`, `build/vice-mcp.log`; check that the terminal stays
quiet (first real use of the `setsid` recipes).

Fixes pushed during this test run: `21fcb43` (vice_ping reports `paused`, no polling
loops), `46893ed` (sequence emulator calls in one codemode script, wait with `tools.bash`
sleep), `93b195b` (nix-c64-dev notes in the RetroDebugger MCP skill), and the commit after
it: bridge patches (no emulation threads, render loop sleeps 16 ms in headless mode; CPU
~135 % -> 5-7 %, latency unchanged) plus detached GUI recipes logging to `build/`.

## What each phase tests

| Phase | Tests |
|---|---|
| A | template, direnv dev shell, `.c64-dev/` links, `just build/run/debug/vice-mcp`, pi trust, `pi mcp list` |
| B | VICE MCP dev loop: build, autostart, `vice_symbols_load`, label breakpoints, cycle stopwatch, screenshots, `c64-dev-loop` skill, c64-kb pitfalls |
| C | RetroDebugger via the `--mcp-live` wrapper: labels from `-symbols`, `retro_memory_last_access`, breakpoints, timeline |
| D | sprite and text: `c64-live-helpers` (screen text), VIC state tools, `$C64_DOCS` VIC article |
| E | release, unpack, reverse engineering: `just release`, `just unpack`, Regenerator 2000 MCP and r2000 skills, retro-archaeology disassembly skills |
| F | optional: SID sound, `vice_sid_get_state`, c64-kb SID pitfalls, `sidplayfp` |

## Phase A: setup and smoke test (no agent)

Uses the pushed repo, as a real project would:

```sh
mkdir -p ~/Projects/C64/agent-test && cd ~/Projects/C64/agent-test
git init
nix flake init -t github:antob/nix-c64-dev
git add -A
direnv allow
```

To test unpushed changes instead, point the input at the local checkout after `flake init`:
`sed -i 's|github:antob/nix-c64-dev|git+file:///home/tob/Projects/C64/nix-c64-dev|' flake.nix`.

Check:

1. `ls -l .c64-dev/` shows `c64-dev-skills`, `c64-kb`, `c64ref`, `docs`,
   `regenerator2000-skills`, `retro-archaeology-skills`, `retrodebugger-skills`.
2. `just build` writes `build/main.prg`, `main.dbg`, `main.vs`.
3. `just run`: VICE shows the border flashing on the raster interrupt.
4. `just debug`: RetroDebugger opens with the program running. In its Settings menu,
   enable "WebSockets debugger server" (saved, only needed once). Leave it open.
5. `just vice-mcp`: x64sc-mcp opens with the program running. Leave it open.
6. Start `pi` in the project and accept project trust. Quit, then run `pi mcp list`:
   `retrodebugger` and `vice` connected (`regenerator2000` disconnected is expected).
   RetroDebugger shows 3 tools there; a session gets the full set a few seconds later.

Report: anything that failed, with output.

## Phase B: dev loop in VICE

Keep `just vice-mcp` running (restart it if you closed it). Start pi in the project and
paste:

> Replace the border flash in src/main.asm with eight horizontal raster bars in different
> colours across the middle of the screen, each 8 raster lines high, changing both border
> and background colour. Keep the KERNAL IRQ chain. Use the vice MCP server: rebuild,
> reload, load the labels, and verify with a screenshot. Then measure how many cycles the
> IRQ handler takes from entry to the jump to $EA31 with the cycle stopwatch, and tell me
> whether the bars are stable (no jitter) and why. Check the relevant c64-kb pitfalls page
> before you write the timing code.

Watch for:

- It asks once whether it may reload `build/main.prg` after builds (from the
  `c64-dev-loop` skill).
- It uses `vice_autostart`, `vice_symbols_load`, a label in `vice_checkpoint_add`,
  `vice_cycles_stopwatch`, `vice_display_screenshot`.
- It reads `$C64_KB/pitfalls/raster-and-badline.md` (or similar) and talks about bad lines.

Report: did the bars work, which tools did it use, the measured cycle count, anything odd
(wrong tool names, path problems, long stalls).

## Phase C: live debugging in RetroDebugger

Close VICE. Start `just debug` (it rebuilds; RetroDebugger loads the new program with
labels). Start a new pi session and paste:

> Use the retrodebugger MCP server only. Confirm the program is running and show the
> disassembly of the IRQ handler with labels. Then find out which instruction last wrote
> $D021 and in which raster line, using retro_memory_last_access. Set a breakpoint on the
> IRQ handler label, report the registers and raster line when it hits, step three
> instructions, then remove the breakpoint and continue. Finally use the timeline to go
> back about 50 frames and tell me what the CPU was doing there, then return to the
> present.

pi starts with "MCP servers need attention: vice / regenerator2000: failed: fetch failed"
when those are not running. Expected; `/mcp` can disable them for the session.

Watch for: labels in the disassembly, `retro_memory_last_access` result with a PC inside
the handler, breakpoint added and removed, `retro_timeline` used.

Report: results per step, and whether the RetroDebugger GUI followed along.

## Phase D: sprite and text

Either emulator. Paste:

> Add a hardware sprite (a simple ball shape you design) that moves left to right and
> bobs up and down on a sine wave, and print the text "AGENT TEST" centred in row 2 using
> the normal screen. Read the VIC-II article in $C64_DOCS for sprite timing if the bars
> start to jitter. Verify the text by reading screen RAM with the c64-live-helpers
> screen-text script (not only a screenshot), and verify the sprite with the VIC/sprite
> state tools.

Watch for: `screen-text.py` used with a memory read, `vice_sprite_get`/`vice_vicii_get_state`
or RetroDebugger memory reads of `$D000-$D010`, a sine table generated in KickAssembler.

Report: does it look right on screen, did the bars stay stable with the sprite crossing
them.

## Phase E: release, unpack, reverse engineering

In a terminal:

```sh
just release                    # crunched build/demo.prg and build/demo.d64
just unpack build/demo.prg      # unp64 on a copy in analysis/
ls analysis/
just r2000 analysis/demo.prg.*  # Regenerator 2000 TUI with MCP on :3000, leave it open
```

Start a new pi session and paste:

> Treat analysis/demo-unpacked.prg as an unknown binary: pretend you have not seen the
> source. Using the regenerator2000 MCP server and the r2000 and 6502 disassembly skills,
> classify the blocks, find and name the IRQ handler, the sine table and the sprite data,
> and add comments. Then export the project as KickAssembler source to
> analysis/demo-unpacked.asm, assemble it with `kickass` (not 64tass) and check that the
> result is byte for byte identical to the unpacked PRG; fix the source until it is. Do not
> read anything under src/ until the export is verified. Then compare your findings with
> src/main.asm and tell me what you got right and wrong. Do not modify anything under src/.

Before pasting, run `pi mcp list` and check that `regenerator2000` is connected, and confirm
the Import Context Setup dialog in the TUI (set the entry point to the SYS target, $080E).

Watch for: r2000 tools used (`r2000_get_blocks`, `r2000_set_label_name`,
`r2000_set_comment`), labels appearing in the Regenerator 2000 TUI, the unpacked file
starting at the original code address, which export tool it finds for KickAssembler, and
whether the roundtrip (`kickass` then `cmp`) matches.

Report: how much it identified correctly, and whether the r2000 skills or the
retro-archaeology skills were picked up.

## Phase F (optional): SID sound

Paste:

> Add a short original three-note arpeggio sound on SID voice 1 that plays once at
> start-up and then every few seconds, driven from the raster IRQ. Check the c64-kb SID
> pitfalls (ADSR bug, hard restart) before choosing envelope values. Verify the SID
> registers with vice_sid_get_state while it plays.

Report: does it sound right, did it follow the ADSR advice.

## Afterwards

- `git log` in the test project shows what the agent changed.
- Note which skills and references were used without being named in the prompt; that is
  the real test of discovery.
- Fix anything found here in nix-c64-dev before converting cp40y.

## Results

### Phase A (2026-11-28): pass

Template from GitHub (`3470dc5`), dev shell, links, build, run, debug, vice-mcp, pi trust
and `pi mcp list` all OK. regenerator2000 "failed: fetch failed" is expected while it is not
running.

Findings:
- VICE warns "configuration file version mismatch (3.9, expected 3.10)": user's
  `~/.config/vice/vicerc` is from VICE 3.9. Settings > Save settings once fixes it for
  `x64sc` and `x64sc-mcp`. Not a template issue.
- `just debug` returns the prompt but RetroDebugger keeps writing `[ERROR]` lines to the
  terminal. All harmless (last cartridge `Action6.crt` restored from `PathCRT` and rejected,
  optional `.labels`/`.watch` files, `KickAss.jar:` entry from the `.dbg`, optional
  fast-reset snapshot).

### Phase B, first attempt (2026-11-28): stopped

The bars worked, then VICE seemed to freeze: the agent's checkpoint had paused it. The run
crawled because:
- the `vice-mcp` skill said `vice_ping` reports `stopped`; it reports `paused`. The agent's
  wait loop never matched and polled up to 200 times per step. Fixed in the skills (also
  `c64-live-helpers`, `c64-dev-loop`), with "do not poll in loops".
- pi-automode sent every MCP call to its classifier (median 1.26 s, 200 calls). The user
  added allow rules for read-only emulator tools to the global automode config.

### Phase B, second attempt (2026-11-29): pass

Eight bars at lines 120-183, colour changes on `line & 7 == 0` (off badlines, from the
c64-kb pitfalls page), KERNAL chain kept. Measured `irq` to `irq_exit`: 4068 cycles.
Analysis: not cycle-stable (0-2 cycle IRQ entry variance plus 7-cycle `CMP $D012/BNE`
loop), one stray pixel moving between bar edges; proposed a fixed delay or a double IRQ.
Used `vice_autostart`, `vice_symbols_load`, label checkpoints, stopwatch, screenshots plus a
PIL pixel check. About 7 minutes.

Findings:
- The agent reported VICE replies arriving "one step late". Cause: pi runs sibling tool
  calls of one assistant message in parallel, so `codemode(run)`, `bash(sleep 1)`,
  `codemode(read)` ran at once; and read calls now skip the classifier (allow rules) while
  run/stopwatch/toggle wait ~0.7 s for it, so reads overtook writes.
- Automode: allow rules worked for reads (ping 28, registers_get 27, checkpoint_list 9);
  110 classifier calls remained (median 0.72 s): codemode 27, stopwatch 24, screenshot 17,
  run 13, run_until 8.
- It did not ask before reloading `build/main.prg`; the prompt said "rebuild, reload".

### Phase C (2026-11-29): pass

Disassembly with labels (`BNE bar` from RetroDebugger, others from `build/main.vs`),
`retro_memory_last_access($D021)` = PC $0862 at line 184 cycle 10, breakpoint at `irq` hit at
line 119, removed and running again, timeline back 50 frames (idle loop, line 311) and
forward to the present. One self-corrected decimal-address slip.

Findings:
- Three `retro_step_instruction` calls in one script, each followed by `retro_cpu_status`,
  read $0837, $0837, $083C. Reproduced headless: a step returns `stepped` before it runs,
  and back-to-back steps get dropped (3 requested, 2 executed). With 0.1 s after each
  step it is exact. The agent only read the `retrodebugger-mcp` skill, not `c64-dev-loop`,
  so it had no wait recipe (tried `await new Promise(r=>0)`, which codemode rejects).
- Automode: all RetroDebugger calls skipped the classifier (read and control rules). 13
  classifier calls left, 10 of them the `codemode` wrapper.

### Bridge resource use (2026-11-29): fixed

`ps` showed two RetroDebugger processes: the GUI from `just debug` and the `--mcp-live`
bridge, a child of the open pi session. Expected, but the bridge used ~135 % CPU and
2.5 GB: upstream bridge mode starts the full app headless, including emulation threads and
a render loop. Patched both: no emulation threads in bridge mode, and MTEngineSDL's
`VID_RenderLoop` sleeps 16 ms per frame in headless mode (it ran unthrottled, a full core
plus Mesa threads). Measured: CPU ~135 % -> 5.4 % idle, 7 % connected; call latency
0.1-0.2 ms before and after; 54 tools, exact steps with 0.1 s wait, clean shutdown. RSS
stays ~2.2 GB (emulator cores still initialised).

Template fixes from this run:
- Done: GUI recipes detach with `setsid -f` and log to `build/<tool>.log`.

### Phase D (2026-11-29): pass

Both features verified in VICE, build clean, `build/main.prg` autostarted after the reset
was approved. Nothing staged or committed.
- Text: "AGENT TEST" at row 2, column 15 (centred, 10 chars). Screen RAM read at $0400
  ($DD00=$97, $D018=$15) and run through `screen-text.py`: two blank rows, then the text
  indented 15 columns.
- Sprite: `vice_sprite_inspect` shows sprite 0 enabled, white, single colour, 24x21, pointer
  at $07F8 to data at $0940 (filled circle with a small highlight).
- Movement: six `vice_sprite_get` samples 0.3 s apart. X 118, 150, 182, 214, 246, 278 (2
  px per frame, wraps at 344). Y 85, 126, 134, 93, 85, 126 from a 64-entry sine table
  (110 +/- 30).
- Timing: position update runs in the raster IRQ after the last bar line. The ball spans
  lines 85 to about 155 and crosses the bars; one screenshot showed clean bar edges.

Findings:
- The VIC-II article in `$C64_DOCS` was not read (the agent saw no jitter), so that
  reference is still untested.
- Jitter was judged from a single frame only; occasional jitter is not ruled out.
- Agent's own problem report (none blocking):
  - `vice_memory_read`: `start` gave "address: missing"; a numeric `address` gave "Cannot
    resolve address: symbol not found"; only a string like `"$dd00"` worked. (Same class
    as the RetroDebugger integer-address note, opposite rule: check the vice-mcp skill.)
  - `vice_sprite_inspect` / `vice_sprite_get` take `sprite_number`, not `sprite`.
  - `vice_display_screenshot` with `path: /tmp/agent-test-shot.png` returned ok but the file
    was not there afterwards. Not a VICE bug: reproduced against the running x64sc-mcp
    (v4.0.0) with curl, the PNG (384x272) exists the moment the reply arrives, for an
    absolute path and for a relative one (resolved against VICE's cwd, the project root).
    `/tmp/agent-test-shot.png` also exists now. Likely cause: the agent read the file in a
    sibling tool call that pi ran in parallel with the screenshot call (same effect as the
    phase B reply ordering). No upstream bug to file.
  - `retro_machine_state` needs a `platform` argument; the agent dropped it.
  - Agent error: `screen-text.py ... | head -0` hit a broken pipe.
  - Cosmetic: the highlight hole in the ball shows the bar colour through.
- Candidate skill fixes (not done): in `vice-mcp`, document the string-address form for
  `vice_memory_read`, the `sprite_number` parameter, and that screenshots must be viewed in a
  later step (done); in `retrodebugger-skill`, note `retro_machine_state`
  needs `platform`.

### Phase E (2026-11-29): pass with findings

`just release` and `just unpack build/demo.prg` worked (Exomizer v3.02+, entry $080d,
saved $0800-$098e). The unpacked file equals `build/main.prg` byte for byte after dropping
unp64's extra `$00` pad byte at $0800 (checked with `cmp`). The agent classified every block
correctly, labelled the IRQ handler (`irq_handler` $0865, ends `jmp $EA31`), `sine_table`
($08E1, 64 entries, formula 110 + 30*sin, truncated) and `sprite_ball` ($0940), plus the
variables, text, colour and line tables. It missed the timing rationale in the source
(BAR_START 120 off badlines, colour loaded before the wait, sprite moved after the bars), the
`irq_exit` label, and the right-border note; it mislabelled the pad byte as program.

Findings:
- `unpack` leaves `demo.prg.080e` (unp64 appends the entry address). Regenerator 2000
  rejects the extension ("Unsupported file extension: .080e"). Test workaround: copy to
  `analysis/demo-unpacked.prg`. The template recipe now renames the output to
  `<name>-unpacked.prg`.
- Regenerator 2000 defaults the entry point to the origin ($0800), not the SYS target
  ($080E), so the Import Context Setup dialog needs the entry changed by hand (could be
  documented in the `just unpack`/`r2000` notes).
- The `r2000_*` tools were not available in the pi session although the TUI listened on
  :3000. The agent worked around it with raw HTTP calls through a helper at `/tmp/r2k/r2k.sh`.
  Cause not established: the TUI was probably started after pi (pi reports the server
  failed at session start and `/mcp` has to reconnect), or the server was up but the
  confirm dialog was still open. Check next time with `pi mcp list` before the prompt.
- `r2000_save_project` failed with "No active project path"; the project must be saved from
  the TUI (a project file path is needed for the MCP call).
- Which r2000 / retro-archaeology skills were read is not reported. Ask the agent.

### Phase E re-run with KickAssembler export (2026-11-29): pass

Same analysis as the first run, plus `analysis/demo-unpacked.asm`. The agent reported that it
assembled with `kickass` and matched `analysis/demo-unpacked.prg` byte for byte (cmp clean,
same sha256) on the first assembly, and read `src/` only afterwards. I did not repeat the
assembly (no kickass or java outside the dev shell); the exported source starts with the
`$00` pad byte under `*=$0800`, which is consistent. Skipped steps and misses as in the
first run: timing rationale, `irq_exit`, unnamed constants (`#$25`, `#<X_WRAP`,
`BAR_START-1`, `BAR_END`), `xlo`/`xhi` as one word, pad byte commented as program.

Findings:
- The r2000 MCP server has no export tool, and `r2000_save_project` fails without a project
  path. Route that worked: save the project from the TUI (File, Save As), then
  `regenerator2000 --headless --assembler kick --export_asm <file>.asm <project>`. The agent
  asked the user to save after finding this out; the prompt should say it up front.
- Save As resolves the filename against the dialog's directory. Typing
  `analysis/demo-unpacked.regen2000proj` gave `analysis/analysis/...` and "No such file or
  directory". Use the bare file name.
- The r2000 tools were available as MCP tools this time (no raw HTTP workaround noted);
  confirm from the session if it matters.
- Exported source keeps the built-in `KERNAL_KEY` for $EA31 and writes the title as
  `screencode_mixed` text; bytes identical to the source's `screencode_upper`.
- agent-test still had the old `unpack` recipe (`demo.prg.080e` re-created at 13:15); it
  picks up the rename after a push, `nix flake update c64-dev` and `direnv reload`.
- Possible follow-up (option 2 or 3 from the earlier discussion): a `just reassemble`
  recipe for the roundtrip check, and the save-then-headless-export steps in the template
  AGENTS.md or a skill.

### Phase F (2026-11-29): pass

By ear (user): the sound plays at start-up and repeats every few seconds; bars and sprite
unaffected. Agent report: D4, F4, A4 (SID frequency 5001, 5947, 7493, correct for PAL) on
voice 1, pulse width $0800, 8 frames per note, repeat after 200 frames of silence (about
4.4 s). `music_init` runs before `cli`, `music` once per frame at the end of the raster IRQ,
after the bars and the sprite update. Envelope from the c64-kb pitfalls: AD $05, SR $63,
test-bit hard restart (gate off at tick 4, AD/SR zeroed at tick 6, TEST at tick 7), write
order gate, AD, SR. It asked before reloading the PRG (the `c64-dev-loop` rule worked this
time). `vice_sid_get_state` showed three full arpeggios with the expected frequencies,
pulse width, volume and gate/AD/SR/TEST sequence; repeat intervals about 4.3 s.

Findings:
- The agent polled `vice_sid_get_state` about 1,350 times (10 ms each) in a loop, against the
  "do not poll in loops" rule in the vice-mcp skill. It worked, but a breakpoint on the music
  routine or one `vice_run_until` plus a few reads would be cheaper.
- It started polling about 5 s after autostart and missed the start-up arpeggio. To check a
  start-up event, set a label breakpoint on `music_init` or the first note before autostart,
  or reset with `run_after` false.
- Frequencies assume a PAL clock; on NTSC the notes are slightly flat.
- Sound quality is only confirmed by the user's ear, not by the agent (it did not listen).

### Follow-ups done after phase F

- vice-mcp and c64-dev-loop skills: catch events with a label breakpoint set before they
  happen instead of polling; address rule corrected (string, a bare number fails).
- Template: `just export-asm <project>` and `just verify-export <project>` (Regenerator
  2000's own `--verify`: export, assemble, diff), AGENTS.md notes on saving the project from
  the TUI, the entry point default, and the missing export tool. `export-asm` was run
  against the phase E project (works). `verify-export` is untested (needs java and
  `KICKASS_JAR` from the dev shell).
- Not done: the `c64-reverse` skill (option 3), pending how the prompt-only run behaves.

### Afterwards checklist (2026-11-29)

`git log` in agent-test: only "Template baseline". All agent work (src/main.asm, analysis/)
is uncommitted, plus `AGENTS.md` and `justfile` changes from `c64-dev-sync`. Session
timestamps in `~/.pi/agent/sessions/...agent-test--` are UTC (CET minus one hour).

Skills and references actually read (from tool calls, not the skill list), per session:

| Phase | Read | Not read |
|---|---|---|
| B (both runs) | `vice-mcp`, `c64-dev-loop` (second run), c64-kb `pitfalls/raster-and-badline.md` (named in prompt), `techniques/raster.md` | |
| C | `retrodebugger-mcp` | `c64-dev-loop`, c64-kb |
| D | `c64-live-helpers` (SKILL.md and `screen-text.py`) | `vice-mcp`, `$C64_DOCS` VIC article |
| E (first) | `r2000-analyze-basic/blocks/routine`, `6502-disassembly` | `6502-commenting`, `r2000-analyze-*` partly |
| E (re-run) | same, plus `c64ref` `c64disasm_en.txt` (ROM commentary, not named in the prompt) | |
| F | c64-kb `pitfalls/sid.md` (named in prompt) | `vice-mcp`, `c64-dev-loop` |

Discovered without being named: `c64-live-helpers` (D, matched "screen-text"), the
`regenerator2000-skills` and `6502-disassembly` skills (E), and `c64ref` (E re-run).

Pattern: the agent reads the skill the prompt points at or the first obvious match, and skips
the general `vice-mcp` and `c64-dev-loop` skills. That explains the phase D errors
(`vice_memory_read` numeric address, `sprite` instead of `sprite_number`) and the phase F
polling of about 1,350 reads: the rules were in `vice-mcp`, which neither session read.
Options (not done): (1) put the three or four critical rules (string addresses, no polling,
sequence calls in codemode, `paused`) into the template `AGENTS.md`, which is always loaded;
(2) make the `vice-mcp` skill description trigger on any `vice_*` tool use; both together are
cheap.
