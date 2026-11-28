# nix-c64-dev

Some C64 development tools in a Nix flake

## Provided tools

- bitmap2spr 0.1.0 (monochrome bitmap to sprite converter)
- C64 man pages (6502 opcodes, section 99)
- C64 ROMs (`c64-roms`, BASIC, KERNAL, chargen and 1541 DOS from nixpkgs VICE, under the names retro-archaeology-skills expects)
- c64ref (mist64 reference: ROM disassemblies, memory map, KERNAL API, I/O registers), git 2026-11-28
- Dali 0.3.5 from Bitfire v1.2
- Exomizer 3.1.2 (from nixpkgs)
- Kick Assembler 5.25
- png2prg 1.12 (PNG to Koala, hires, charset and sprites; no upstream licence, marked unfree)
- Regenerator 2000 1.0.0-beta0 (interactive 6502 disassembler with MCP server)
- Regenerator 2000 skills (`regenerator2000-skills`, from regenerator2000-template), git 2026-11-14
- retro-archaeology-skills (agent skills for 6502/C64 reverse engineering), git 2026-11-22
- RetroDebugger v1.0.0 (master, `retrodebugger`)
- RetroDebugger devel 2026-11-04 (`retrodebugger-devel`, binary `retrodebugger-devel`, extra MCP tools: timeline, memory last access, disk and 1541 drive)
- RetroDebugger MCP skill (`retrodebugger-skill`, from the devel source)
- Spindle 3.1
- unp64 2.43 (generic C64 unpacker; no upstream licence, marked unfree)
- vice-mcp 4.0.0 (VICE 3.10 with an MCP server; binaries have a `-mcp` suffix, e.g. `x64sc-mcp -mcpserver`)

## Dev shell

`nix develop` (or `use flake` with direnv) provides all of the above plus these from nixpkgs:
VICE 3.10 (`x64sc`, `c1541`, `petcat`, `cartconv`), cc65 2.19, ACME 0.97, 64tass 1.60,
xa 2.4.1, cc1541 4.2, sidplayfp 3.2.3, JRE 21, just, and Python 3 with Pillow, mido and py65.

Environment: `KICKASS_JAR`, `C64_ROM_DIR`, `C64REF`, and `MANPATH` with the 6502 man pages.
