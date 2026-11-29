# AGENTS.md

C64 project built with KickAssembler. Tools, emulators, skills and MCP servers come from the
`nix-c64-dev` flake through the dev shell (direnv `use flake`). Run pi inside that shell so
the MCP commands resolve.

## Layout

- `src/main.asm`: entry point. Other sources and data are included from it.
- `build/`: build output (`main.prg`, `main.dbg` for RetroDebugger, `main.vs` VICE labels). Not tracked.
  Emulators started by `just` log to `build/vice.log`, `build/vice-mcp.log` and `build/retrodebugger.log`; read them when an emulator misbehaves.
- `skills/`: project-specific agent skills.
- `originals/`: unmodified input binaries and disk images, when reverse engineering. Read only.
- `analysis/`: everything derived from `originals/` (unpacked files, disassembly, notes). The `.regen2000proj` and exported `.asm` are tracked; `*.prg` and `*.prg.*` binaries are gitignored (regenerate with `just unpack`).
- `.c64-dev/`: symlinks into the Nix store (shared skills, c64ref, c64-kb, docs), refreshed on shell entry. Not tracked, do not edit.

## Commands

`just --list` shows all recipes. The main ones:

- `just build`: assemble. Run it after every source change.
- `just run`: VICE, no agent access.
- `just debug` (alias `rd`): RetroDebugger with labels and debug info. The `retrodebugger` MCP server connects to it.
- `just vice-mcp`: VICE with its MCP server on :6520. Load labels with `vice_symbols_load` (absolute path of `build/main.vs`) after each build.
- `just r2000 <file>`: Regenerator 2000 on a binary, MCP server on :3000.
- `just unpack <file>`: unp64 on a copy in `analysis/`, result `analysis/<name>-unpacked.prg`.
- `just export-asm <project>`: KickAssembler source from a saved `.regen2000proj`. `just verify-export <project>`: export, assemble and diff against the original binary.
- `just disk`, `just release`, `just clean`.

The user starts the emulators. If an MCP server is disconnected, ask the user to start it
rather than launching GUI programs yourself.

## Which emulator for what

- RetroDebugger (`retrodebugger` MCP): "who last wrote this byte" (`retro_memory_last_access`), rewinding (`retro_timeline`), 1541 drive CPU and DOS status, the user watching memory and code maps.
- VICE (`vice` MCP): VIC-II, SID and CIA state, loading symbols at runtime, coverage, frame stepping, full keyboard matrix, `.vsf` snapshots used by the graphics extraction skill.
- Regenerator 2000 (`regenerator2000` MCP): a persistent, editable disassembly (blocks, labels, comments, xrefs). The MCP server has no export tool and cannot save without a project path: ask the user to save the project from the TUI (File, Save As, bare file name, it lands in the dialog's directory), then run `just export-asm` and `just verify-export`. In the TUI's Import Context Setup dialog the entry point defaults to the origin; for a BASIC stub it is the SYS target.
- Offline first: disassembly, decoding and unpacking with the skills and tools before live questions. MCP round trips are slow.

## Emulator MCP rules

Read the `vice-mcp` and `c64-dev-loop` skills before the first `vice_*` or `retro_*` call. The rules that cost the most time when skipped:

- Addresses in `vice_*` tools are strings (`"$d020"` or a label). In `retro_*` tools they are integers (`0x0837`). Parameter names differ from what you might guess (`sprite_number`, `platform`): check the tool schema.
- Put dependent calls (run, wait, read) in one `codemode` script. pi runs the tool calls of one message in parallel. Wait with `await tools.bash({command: "sleep 0.1"})`.
- `vice_ping` reports `running` or `paused`, never `stopped`. Do not poll in loops: set a label breakpoint before the event, then read once.
- RetroDebugger steps run asynchronously: wait about 0.1 s after each `retro_step_*`.
- Ask before reloading `build/main.prg` or resetting the machine.

## Reference

- `$C64REF` (also `.c64-dev/c64ref`): mist64 c64ref, plain text. Grep it before searching the web. Files under `src/`, several sources per topic (the suffix names the book):
  - `c64io/c64io_mapc64.txt` (Mapping the C64), `c64io_prg.txt` (Programmer's Reference Guide): I/O registers. VIC-II `$D000`, SID `$D400`, colour RAM `$D800`, CIA1 `$DC00`, CIA2 `$DD00`.
  - `c64mem/c64mem_*.txt`: RAM map (zero page, system variables, vectors). `c64mem_mapc64.txt` is the most detailed.
  - `kernal/kernal_*.txt`: KERNAL jump table API (`$FF81`-`$FFF3`), arguments and registers.
  - `c64disasm/c64disasm_en.txt`: commented BASIC and KERNAL ROM disassembly. The other `c64disasm_*` files are alternative commentaries of the same ROMs.
  - `6502/cpu_6502.txt`: 6502 opcodes with flags and cycles, including the undocumented ones.
  - `charset/`, `colors/`: character ROM data and the colour palette.
- `$C64_KB` (also `.c64-dev/c64-kb`): c64-kb, a C64 knowledge base written for coding agents (markdown, claims marked as measured in VICE or unverified). Grep it for how-to and gotchas:
  - `hardware/`: `vic-ii-reference.md`, `sid-reference.md` (6581 vs 8580, ADSR rates), `cia-reference.md`, `c64-memory-map.md`, `kernal-routines-reference.md`, `pal-ntsc-reference.md`, `6510-cpu-reference.md`, `6502-illegal-opcodes.md`.
  - `pitfalls/`: known traps by area (`raster-and-badline.md`, `sid.md`, `cia.md`, `banking.md`, `sprite.md`, `kernal-and-io.md`, ...). Check the relevant one before writing timing, interrupt or banking code.
  - `techniques/`: how effects and subsystems are done (raster, sprite, scroll, music-sid, memory-banking, loaders-packers, maths, ...).
  - `recipes/kickassembler/`: working KickAssembler listings for common effects and routines.
  - `formats/`: file formats (PRG, D64, SID, CRT, ...) and IEC/disk details.
- `$C64_DOCS` (also `.c64-dev/docs/`): single reference texts.
  - `sid-yannes-interview.txt`: the SID designer on its internals (oscillator, waveforms, envelope, filter).
  - `sid-file-format.txt`: HVSC PSID/RSID file format, v1 to v5.
- `$C64_DOCS/vic-article.txt`: Christian Bauer's VIC-II article. Bad lines, memory access and cycle timing per raster line, sprites, border units, interrupts, and effects (hyperscreen, FLD, FLI, linecrunch, VSP, sprite stretching). About 35k tokens: grep the numbered contents at the top, then read only the section you need.
- `$C64_ROM_DIR`: stock BASIC, KERNAL, chargen and 1541 DOS ROMs.
- `man -s 99 <opcode>`: 6502 opcode pages, e.g. `man -s 99 lda`. Plain `man cmp` would open the coreutils page.

## Working on 6502 code

Assume normal programming practice unless the code shows otherwise. Do not stall on
unlikely possibilities:

- A subroutine clobbers only what it visibly writes. Do not save registers around calls
  "just in case"; check the callee instead.
- Decimal mode is off unless a `SED` is in the path.
- Self-modifying code, jumps into the middle of instructions and stack tricks need evidence
  (a store into code, an odd branch target). Look for it in loaders, crunchers and copy
  protection, not in ordinary routines.
- State uncertainty once, pick the likely reading, and move on. Check it with the emulator
  (a breakpoint or a memory read) when it matters, rather than reasoning in circles.

## Rules

- Never reset the machine, load or attach media, or write memory in an emulator without asking.
- Save a snapshot before patching memory or experimenting, and restore it between experiments.
- Never modify files in `originals/`. Write derived output to `analysis/`.
