# nix-c64-dev

Some C64 development tools in a Nix flake

## Provided tools

- bitmap2spr 0.1.0 (monochrome bitmap to sprite converter)
- C64 ROMs (`c64-roms`, BASIC, KERNAL, chargen and 1541 DOS from nixpkgs VICE, under the names retro-archaeology-skills expects)
- C64 dev skills (`c64-dev-skills`): agent skills `c64-dev-loop`, `vice-mcp` and `c64-live-helpers` (screen text and keyboard buffer scripts), from `skills/` in this repo
- C64 docs (`c64-docs`): 6502 opcode man pages (section 99), Christian Bauer's VIC-II article (2024-09-29 revision), the Bob Yannes SID interview (1996) and the HVSC SID file format spec
- c64-kb 0.30.0 (`c64-kb`): docs of bdgscotland's C64 knowledge base for coding agents (hardware, pitfalls, techniques, recipes), without images
- c64ref (mist64 reference: ROM disassemblies, memory map, KERNAL API, I/O registers), git 2026-11-28
- Dali 0.3.5 from Bitfire v1.2
- Exomizer 3.1.2 (from nixpkgs)
- Kick Assembler 5.25
- kickass_ls 1.1.1 (Kick Assembler language server: diagnostics, hover, document formatting over LSP only; started as `kickass_ls`, tables preconfigured)
- png2prg 1.12 (PNG to Koala, hires, charset and sprites; no upstream licence, marked unfree)
- Regenerator 2000 1.0.0-beta0 (interactive 6502 disassembler with MCP server)
- Regenerator 2000 skills (`regenerator2000-skills`, from regenerator2000-template), git 2026-11-14
- retro-archaeology-skills (agent skills for 6502/C64 reverse engineering), git 2026-11-22
- RetroDebugger devel branch 2026-11-04 (`retrodebugger`, with the MCP timeline, memory last access, disk and 1541 drive tools; bridge mode patched to stay light)
- RetroDebugger MCP skill (`retrodebugger-skill`, from the RetroDebugger source, with nix-c64-dev notes)
- `retrodebugger-mcp-live`: starts the RetroDebugger `--mcp-live` bridge with its settings and logs under `$XDG_RUNTIME_DIR`, so pi sessions do not rewrite `~/.RetroDebugger` or add logs to `~/.cache/MTEngine`
- Spindle 3.1
- unp64 2.43 (generic C64 unpacker; no upstream licence, marked unfree)
- vice-mcp 4.0.0 (VICE 3.10 with an MCP server; binaries have a `-mcp` suffix, e.g. `x64sc-mcp -mcpserver`)

## Dev shell

`nix develop` (or `use flake` with direnv) provides all of the above plus these from nixpkgs:
VICE 3.10 (`x64sc`, `c1541`, `petcat`, `cartconv`), cc65 2.19, ACME 0.97, 64tass 1.60,
xa 2.4.1, cc1541 4.2, sidplayfp 3.2.3, JRE 21, just, and Python 3 with Pillow, mido and py65.

Environment: `KICKASS_JAR`, `C64_ROM_DIR`, `C64REF`, `C64_DOCS`, `C64_KB`, and `MANPATH` with the 6502 man pages.

It also sets `PI_AUTOMODE_SETTINGS_JSON` with pi-automode `permissions.allow` rules for the
`vice` and `retrodebugger` MCP tools (inspection, pause, step, breakpoints, watches; no memory
writes, no machine reset). They apply only to Pi sessions started in the shell. Edit
`tools/automode-rules.nix` to change them.

## New project

```sh
mkdir my-demo && cd my-demo && git init
nix flake init -t github:antob/nix-c64-dev
direnv allow            # builds the shell, creates .c64-dev/
just build              # KickAssembler -> build/main.prg (+ .dbg, .vs)
just run                # VICE
```

The template contains `flake.nix` (uses this flake's dev shell), `.envrc`, `justfile`,
`AGENTS.md`, `.pi/settings.json` (skills), `.pi/mcp.json` (MCP servers), `.gitignore` and
`src/main.asm`. Project-specific skills go in `skills/`.

On shell entry the dev shell links the shared skills (this repo's and upstream ones), c64ref, c64-kb and the docs into `.c64-dev/` (only in
directories with `.pi/settings.json`). The links point into the Nix store and are refreshed
on every entry.

## Working with the agent

1. Start the emulators the agent should use, from the project shell:
   - `just debug` (alias `rd`): RetroDebugger with labels and debug info. Enable
     "WebSockets debugger server" in its Settings menu once; the `retrodebugger` MCP entry
     (`retrodebugger-mcp-live`, a wrapper around `retrodebugger --mcp-live`) bridges to it.
   - `just vice-mcp`: `x64sc-mcp` with the MCP server on 127.0.0.1:6520. The agent loads labels
     with `vice_symbols_load`.
   - `just r2000 <file>`: Regenerator 2000 TUI on a binary, MCP server on 127.0.0.1:3000.
   - `just export-asm <project>` / `just verify-export <project>`: KickAssembler source from a
     `.regen2000proj` saved in the TUI, and the export-assemble-diff roundtrip check.
   RetroDebugger's WebSockets server listens on all network interfaces while enabled.
2. Start `pi` in the project directory, inside the dev shell. Servers that are not running
   show as disconnected and reconnect on the next call; `/mcp` toggles them per session.
3. Ask in plain language.

## Converting an existing project

1. Replace `flake.nix` with the template's, keep project extras.
2. Replace `.envrc` with `use flake`.
3. Convert the build to the template's `justfile`, keep project settings (names, flags).
4. Copy `.pi/`, `AGENTS.md`, `skills/` and the `.gitignore` entries from the template.
5. `nix flake update`, `direnv allow`, `just build`.

## Updating

- In a project: `nix flake update c64-dev`. `.c64-dev/` is re-linked on the next shell entry.
- Template files (`justfile`, `AGENTS.md`, `.pi/`, `.envrc`, `.gitignore`, `flake.nix`) are
  copies and do not update by themselves. After `nix flake update c64-dev`, run
  `c64-dev-sync` in the project: it shows a diff per file and asks before overwriting.
  `c64-dev-sync --check` only lists differences (exit 1 on drift), `--yes` overwrites all.
  `src/` and `skills/` are never touched. Review the result with `git diff`.
