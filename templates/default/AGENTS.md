# AGENTS.md

C64 project built with KickAssembler. Tools, emulators, skills and MCP servers come from the
`nix-c64-dev` flake through the dev shell (direnv `use flake`). Run pi inside that shell so
the MCP commands resolve.

## Layout

- `src/main.asm`: entry point. Other sources and data are included from it.
- `build/`: build output (`main.prg`, `main.dbg` for RetroDebugger, `main.vs` VICE labels). Not tracked.
- `skills/`: project-specific agent skills.
- `originals/`: unmodified input binaries and disk images, when reverse engineering. Read only.
- `analysis/`: everything derived from `originals/` (unpacked files, disassembly, notes).
- `.c64-dev/`: symlinks into the Nix store (shared skills, c64ref, docs), refreshed on shell entry. Not tracked, do not edit.

## Commands

`just --list` shows all recipes. The main ones:

- `just build`: assemble. Run it after every source change.
- `just run`: VICE, no agent access.
- `just debug` (alias `rd`): RetroDebugger with labels and debug info. The `retrodebugger` MCP server connects to it.
- `just vice-mcp`: VICE with its MCP server on :6520 and labels loaded.
- `just r2000 <file>`: Regenerator 2000 on a binary, MCP server on :3000.
- `just unpack <file>`: unp64 on a copy in `analysis/`.
- `just disk`, `just release`, `just clean`.

The user starts the emulators. If an MCP server is disconnected, ask the user to start it
rather than launching GUI programs yourself.

## Which emulator for what

- RetroDebugger (`retrodebugger` MCP): "who last wrote this byte" (`retro_memory_last_access`), rewinding (`retro_timeline`), 1541 drive CPU and DOS status, the user watching memory and code maps.
- VICE (`vice` MCP): VIC-II, SID and CIA state, loading symbols at runtime, coverage, frame stepping, full keyboard matrix, `.vsf` snapshots used by the graphics extraction skill.
- Regenerator 2000 (`regenerator2000` MCP): a persistent, editable disassembly (blocks, labels, comments, xrefs) and export back to assembler source.
- Offline first: disassembly, decoding and unpacking with the skills and tools before live questions. MCP round trips are slow.

## Reference

- `$C64REF` (also `.c64-dev/c64ref`): mist64 c64ref, plain text ROM disassemblies, memory map, KERNAL API, I/O registers, opcodes. Grep it before searching the web.
- `$C64_DOCS/vic-article.txt` (also `.c64-dev/docs/`): Christian Bauer's VIC-II article. Bad lines, memory access and cycle timing per raster line, sprites, border units, interrupts, and effects (hyperscreen, FLD, FLI, linecrunch, VSP, sprite stretching). About 35k tokens: grep the numbered contents at the top, then read only the section you need.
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
