# Agent-driven C64 development: plan

Status: Phases 1 to 5 done, open items under Phase 5 result. Sources inspected 2026-11-28.

## Decisions

1. KickAssembler is the template default.
2. The vice-mcp fork is acceptable.
3. Skills and MCP config per project, via the template.
4. direnv is used.
5. RetroDebugger tracks the `devel` branch. Since 2026-11-29 it is the only RetroDebugger
   build: the master build was dropped and `retrodebugger-devel` renamed to `retrodebugger`
   (package and binary). Older notes below still use the old names.
6. No container. pi-automode is the guard.
7. just instead of make: the template has a `justfile`, cp40y's Makefile gets converted.
8. Plain `mkShell` instead of devenv (confirmed). devenv in cp40y only uses
   `packages` and `enterShell`, both plain `mkShell` features. Its extras (processes via
   `devenv up`, services, git hooks, languages) are unused, and the GUI emulators are
   better started on demand by just recipes. Cost of devenv: two extra inputs plus a
   cachix substituter, `--no-pure-eval` (impure, slower eval), `.devenv/` state, and
   nixpkgs pinned to `devenv-nixpkgs/rolling`, which `nix-c64-dev` then follows.
9. Include all recommended additional tools: Regenerator 2000 (with its template skills),
   c64ref, unp64, 64tass/ACME/ca65/xa, cc1541, sidplayfp.
10. Of the optional tools only png2prg is included. sim6502, Ghidra/ReVa, GoatTracker,
    Ultimate 64 MCP, nibtools/opencbm are skipped.
11. Done: `tools/exomizer.nix` removed, `packages.exomizer` now re-exports nixpkgs
    `exomizer` (same version 3.1.2, also ships `exobasic`), so consumers keep using
    `tools.exomizer`. nixpkgs marks it unfree, so `flake.nix` imports nixpkgs with an
    `allowUnfreePredicate` limited to `exomizer`; consumers need no unfree config.
    Rule going forward: every tool a C64 project needs is exported by this flake (as a
    package and in the dev shell), including plain nixpkgs ones.
12. cp40y is not touched during this work. It is converted after the template is done.

## Reference project: `~/Projects/C64/cp40y`

Typical pre-agent project, to be converted after the template exists.

- `flake.nix`: devenv (`cachix/devenv-nixpkgs/rolling`), `nix-c64-dev` as input with
  `nixpkgs.follows`. Packages: `vice`, `jre`, `cc1541`, `c64-debugger` (nixpkgs),
  `kickassembler`, `retrodebugger`, `exomizer`. `enterShell` exports `KICKASSJAR` and
  `MANPATH` (c64-manpages).
- `.envrc` is gitignored (and blocked from agent reads by pi-automode's `.env*` rule).
- `Makefile`: `build`, `run` (x64sc), `debug` (c64debugger with `-debuginfo` and
  `-autojmp`), `disk`/`run-disk`/`debug-disk` (cc1541), `release` (exomizer sfx + D64),
  `clean`. KickAssembler flags `-debug -debugdump -showmem`, entry `src/main.asm`, output
  `build/`. Runs `java -jar $(KICKASSJAR)` (`?= ./tools/KickAss.jar`).
- `.vscode/settings.json` for the VS Code KickAssembler extension (debugger
  c64debugger with `-symbols` from `-vicesymbols` output).
- `src/main.asm` + `macros.asm`, `assets/music/*.sid` loaded with `LoadSid`. Raster IRQ
  demo style code.

Consequences for the template:

- Convert the Makefile to a `justfile` (decision 7). Same recipe names: `build`, `run`,
  `debug`, `disk`, `run-disk`, `debug-disk`, `release`, `clean`. just has no file-based
  rebuild, so recipes that need the PRG depend on `build`; KickAssembler is fast enough.
- The dev shell exports `KICKASS_JAR` only (the name Regenerator 2000 reads), not
  `KICKASSJAR`. Recipes call the `kickass` wrapper; anything that needs the jar uses
  `KICKASS_JAR`. cp40y's `KICKASSJAR` goes away with its Makefile.
- devenv vs plain `mkShell`: see decision 8. Put the dev shell in this flake
  (`devShells.default`) so project flakes stay a few lines.
- Add `-vicesymbols` to the KickAssembler flags so VICE gets labels, keep `-debugdump`
  for RetroDebugger.
- Replace `c64debugger` (nixpkgs, old) with our `retrodebugger` in `debug` targets, and
  add `-symbols`/`-debuginfo` so labels show up in MCP disassembly.
- New targets: `rd` (RetroDebugger GUI for the agent, WebSockets server on),
  `vice-mcp` (`x64sc-mcp -mcpserver -autostart build/main.prg`; labels via `vice_symbols_load`,
  see Phase 5).
  Existing `run`/`debug` stay as they are.
- Template ships `.envrc` (tracked in this repo under `templates/default/`, copied by
  `nix flake init`, gitignored in the project as today). With `mkShell` it shrinks to the
  nix-direnv bootstrap, `watch_file flake.nix flake.lock` and `use flake`.

## How this repo is used (target state)

This flake is the single dependency of every C64 project. A project does not list tools
itself; it takes the dev shell, skills and agent config from here.

Outputs:

- `packages.<system>.<tool>`: every tool individually (own derivations and re-exported
  nixpkgs ones), for use outside the dev shell, e.g.
  `nix run github:antob/nix-c64-dev#retrodebugger`.
- `devShells.<system>.default`: all tools, plus `KICKASS_JAR`, `MANPATH` (6502 man pages from `c64-docs`),
  `C64_ROM_DIR`, `C64REF`, and a shellHook that refreshes the `.c64-dev/` symlinks (skills,
  c64ref) in the project directory.
- `templates.default`: the project skeleton (flake.nix, .envrc, justfile, AGENTS.md,
  .pi/settings.json, .pi/mcp.json, .gitignore, src/main.asm).

### New project

```sh
mkdir my-demo && cd my-demo && git init
nix flake init -t github:antob/nix-c64-dev
direnv allow            # builds the shell, creates .c64-dev/
just build              # KickAssembler -> build/main.prg (+ .dbg, .vs)
just run                # x64sc, no agent involved
```

The project `flake.nix` is a few lines: one input (`c64-dev`, with its own nixpkgs) and
`devShells.default = c64-dev.devShells.${system}.default` (or `mkShell { inputsFrom = ...;
packages = [ extras ]; }` when a project needs more).

### Working with the agent

1. Start the emulator(s) you want the agent to use, from the project shell:
   - `just rd`: RetroDebugger GUI with the program and debug info loaded, WebSockets
     server on. pi's `retrodebugger` MCP entry bridges to it (`--mcp-live`).
   - `just vice-mcp`: x64sc-mcp with the MCP server on :6520 (labels via `vice_symbols_load`).
   - `just r2000 <file>`: Regenerator 2000 on a binary, MCP server on.
2. Start `pi` in the project directory (inside the direnv shell, so MCP commands resolve).
   Servers that are not running show as disconnected and reconnect on the next call;
   `/mcp` enables or disables them per session.
3. Ask in plain language. Skills are picked up from `.pi/settings.json`; project-specific
   skills go in `skills/` in the project.

Typical development loop: edit source, the agent runs `just build`, loads into the running
emulator, breaks on labels, checks registers, memory and screenshots, iterates.

Typical reverse engineering flow: originals in `originals/` (read-only), `just unpack`
(unp64), offline disassembly with the skills and Regenerator 2000, then targeted live
questions in RetroDebugger (last access, timeline, drive) or VICE (coverage, chip state,
frame stepping). Derived output goes to `analysis/`.

### Converting an existing project (e.g. cp40y)

1. Replace `flake.nix` with the template's, drop devenv inputs, keep project extras.
2. Replace `.envrc` with the template's (`use flake`).
3. Convert the Makefile to the template's justfile, keep project-specific settings (disk
   name, release name).
4. Copy `.pi/`, `AGENTS.md`, `.gitignore` entries (`.c64-dev/`, `.direnv/`) from the
   template.
5. `nix flake update`, `direnv allow`, `just build`.

### Updating

- In a project: `nix flake update c64-dev`. The shellHook re-points `.c64-dev/` to the new
  store paths on the next shell entry.
- Template changes (new recipes, MCP entries, skill list) do not propagate automatically.
  Re-run `nix flake init -t` in a scratch dir and diff, or copy the changed files.

### Maintaining this repo

- Add a tool: `tools/<name>.nix` (or re-export from nixpkgs), add to `packages`, the dev
  shell and the README tool list.
- Bump a pinned source: follow the hash procedure in `AGENTS.md`. RetroDebugger `devel`
  and MTEngineSDL must be bumped together.
- Bump retro-archaeology-skills or regenerator2000-template: check for new or removed
  skills and update the template's `.pi/settings.json` list.
- Check cheaply with `nix eval`, build the heavy ones (`retrodebugger`, `vice-mcp`)
  only when needed.

## Goal

Use this flake as the single source for a pi agent setup that can build, run, debug and
reverse engineer C64 programs and demos: tools, emulators with MCP servers, and skills.

## Findings

### RetroDebugger MCP (already in our build)

- Our pinned rev `73e1342` is current upstream master and already contains the MCP server
  (`src/Remote/MCP/CMCPServer.cpp`). No build change needed.
- Transport is stdio JSON-RPC. Three modes:
  - `--mcp-server`: GUI app with its own stdio MCP. The MCP client owns the process.
  - `--mcp-headless`: same, no window.
  - `--mcp-live`: windowless stdio bridge that connects over WebSocket to an already running
    GUI (`127.0.0.1:3563/stream`, override with `--host/--port/--path`). The GUI must have
    "WebSockets debugger server" enabled in settings (persisted in `~/.RetroDebugger/`).
- ~45 tools: `retro_load`, `retro_pause/continue/reset`, step instruction/cycle/subroutine,
  breakpoints, memory breakpoints, watches, `retro_memory_read/write/search`,
  `retro_search_pattern`, `retro_disassemble` (with labels), `retro_assemble`,
  `retro_code_map` (executed-code tracking), `retro_screenshot`, joystick/key input,
  snapshots, cycle/frame counters, warp. VIC/SID/CIA/1541 registers are WebSocket-only, not
  MCP tools yet.
- Skill: `docs/mcp/retrodebugger-mcp-skill.md` in the RetroDebugger source. Can be installed
  from our derivation's `src`.
- No MCP tool for loading symbols. Symbols come from the CLI at GUI launch: `-symbols`,
  `-debuginfo` (KickAssembler `-debugdump`), `-breakpoints`, `-prg`, `-d64`, `-autojmp`.
- The `devel` branch (`82a8988`, 2026-11-04) has 10 more MCP tools, mostly contributed by
  the talk author's harness: `retro_timeline` (rewind to a retained frame),
  `retro_memory_last_access` (when was this address last read/written, the feature the
  talk cites as the reason to pick RetroDebugger over VICE), `retro_disk_attach/detach`,
  `retro_disk_directory`, `retro_drive_dos_status`, `retro_drive1541_state/pause/run_until`,
  `retro_shutdown`. Docs in `docs/mcp/` and `docs/mcp-server/`. Master lacks all of them.
  Pinning `devel` is worth it for reverse engineering (disk protection work especially).

### VICE

- Upstream VICE (nixpkgs `vice` 3.10) has no MCP. It has the binary monitor
  (`-binarymonitor`, port 6502) and the text remote monitor (`-remotemonitor`, port 6510).
- `barryw/vice-mcp`: fork of the VICE SVN mirror with an MCP server compiled in
  (`--enable-mcp-server`, needs libmicrohttpd). Streamable HTTP at
  `http://127.0.0.1:6520/mcp`, started with `x64sc -mcpserver`. 62 tools: execution,
  run_until, frame advance, registers, banked memory, search/compare/fill, checkpoints with
  conditions and groups, coverage map, sprite/VIC-II/SID/CIA state, disk attach/list/sector
  read, autostart, screenshots, keyboard matrix/joystick/paddle, symbols load/lookup
  (KickAssembler and VICE label files), backtrace, cycle stopwatch, snapshots. Active
  (last push 2026-11-14, release v4.0.0 with Linux GUI and headless zips), small project
  (7 stars), goal is upstreaming. Also used by `barryw/sim6502` (6502 unit tests on VICE).
- `nutshot2000/vice64-mcp`: Node stdio MCP over the upstream binary monitor. Works with
  stock VICE but has 0 stars, and real key presses are Windows only. Fallback only.

### retro-archaeology-skills (David Youd, CRX 2026 talk)

- Built with pi. Harness agnostic `SKILL.md` directories plus Python 3.10+ helpers in
  `shared/6502/` (dis6502, cfg6502, cpu6502, decode-loop) and per-skill scripts.
- Skills: 6502-disassembly, 6502-commenting, 6502-code-reuse, 6502-size-reduction,
  6502-forth-reversing, c64-graphics-extraction, c64-music-extraction,
  game-mechanics-reversing, pcode-disassembly, c64-disk-preservation-cracking,
  c64-rom-reference, c64-basic-v2-rnd-analysis, retrodebugger-windows-build (not needed).
- Must stay an intact tree: skills reference `shared/6502/` by relative path.
- ROMs: `C64_ROM_DIR` env var, expects `basic.bin`, `kernal.bin` (rev 3), `chargen.bin`,
  `dos1541.bin` (325302-01+901229-05). The Windows VICE ROM import doc is unnecessary on
  Nix: the same files ship in nixpkgs `vice` under `share/vice/`.
- Optional deps: Pillow (GIF export), ca65/ld65 (cc65), LilyPond, gcc. VICE `x64sc` is used
  for VSF snapshots (graphics extraction) and `-debugcart`/`-limitcycles` headless runs
  (music extraction).

### pi side

- pi 1.6 has built-in MCP. Config: `~/.pi/agent/mcp.json` or project `.pi/mcp.json`
  (trusted projects). stdio and streamable HTTP. Exposure `codemode` (default), `deferred`,
  `direct`. `/mcp` toggles servers per session.
- pi connects every enabled server at session start. So `--mcp-server` would open a
  RetroDebugger window for every pi session. Use `--mcp-live` (bridge to a GUI you start
  yourself) instead. An HTTP server that is not running just shows as disconnected and
  reconnects on next call.
- Skills: `.agents/skills/` (project, discovered recursively) or `skills: [...]` paths in
  `.pi/settings.json`.
- Note: `~/.pi/agent/package.json` pins pi 1.5.2, the global binary is 1.6.0.

### Takeaways from the CRX 2026 talk

- Setup in the talk: pi in a Docker container (prompt injection risk from disk images and
  web pages), RetroDebugger on the host, a self-written pi extension plus proxy bridging
  them. Not published; the author says to let the agent build its own. We avoid this with
  pi's built-in MCP and no container. Sandboxing is an open decision (pi-automode is the
  current guard).
- Recommended pi setup: codemode and tool search on (already the case here), session
  search, web access, a context compression extension.
- Headless RetroDebugger for unattended runs, GUI when you want to watch (he switched for
  the game-playing work, and it helped debug MCP issues). `--mcp-live` gives us the GUI
  variant; `--mcp-headless` the other.
- Helpers the harness ended up writing, because per-character MCP calls were slow or
  repeated reasoning wasted tokens: keyboard buffer injector, memory range compare, D64
  creator, D64 directory reader, screen text reader (screen codes to text, VIC bank aware),
  READY prompt detector using a breakpoint instead of screenshots. Some are now RD devel
  tools or vice-mcp tools; the rest belong in our own skill as scripts.
- Snapshot after long loads, restore to that baseline between experiments.
- Offline first: disassembly, deobfuscation (XOR/subtract loops emulated by a 6502 core),
  decompilers. MCP round trips are slow, so live emulation is for targeted questions.
- Models are over-cautious on 6502 work (register clobbering, BCD mode, unlikely control
  flow). Project AGENTS.md should tell it to assume normal programming practice and not
  chase every uncertainty.
- Real-time games: "make the game wait for the AI". Run N frames with fixed input, pause,
  decide, repeat. vice-mcp `vice.frame.advance` + joystick fits directly.
- Real hardware (Ultimate 64 / Ultimate II+) can be MCP controlled too. Out of scope for
  now.
- His harness had a skill for writing RetroDebugger PRs (motivation first, repro steps,
  never touch CI tests or others' docs). Worth copying if we start contributing.

### Other related tools (researched 2026-11-28)

Versions are from this flake's nixpkgs (`nix eval`) unless marked as upstream.

Included (decisions 9 and 10):

| Tool | What it adds | Source |
|---|---|---|
| Regenerator 2000 | Interactive 6502 disassembler focused on Commodore machines (TUI, xrefs, undo). MCP server (stdio `--mcp-server-stdio` or HTTP :3000), headless batch mode, live VICE binary-monitor connection, reads PRG/D64/T64/CRT/VSF, imports/exports VICE labels, exports `.asm` for KickAssembler/64tass/ACME/ca65 with `--verify` round-trip assemble and compare. Companion `regenerator2000-template` repo ships five agent skills (`r2000-analyze-program/blocks/routine/symbol/basic`). Fills the gap between the Python disassembly scripts and a persistent, editable disassembly project. | upstream Rust, Apache-2.0, v1.0.0-beta0 (2026-11-21), 165 stars. Not in nixpkgs: `buildRustPackage` |
| c64ref (mist64) | Machine-readable reference: commented KERNAL/BASIC ROM disassemblies from several sources, memory map, KERNAL API, I/O registers, 6502 opcodes, charset, colours. Plain text, so the agent can grep it locally instead of the web. | upstream, BSD-2, active. Package as a source tree |
| unp64 | Generic unpacker for crunched/packed PRGs (Exomizer, ByteBoiler and many cracker packers). First step for most demos and cracked releases before disassembly. | upstream C, mirror `ricardoquesada/unp64` (has Linux release builds). Not in nixpkgs |
| 64tass, ACME, ca65/ld65, xa | Extra assemblers. Needed for Regenerator 2000 `--verify`, the retro-archaeology examples (ca65) and Spindle (xa). KickAssembler stays the default. | nixpkgs: `_64tass` 1.60, `acme` 0.97, `cc65` 2.19, `xa` 2.4.1 |
| cc1541 | D64 creation already used by cp40y. | nixpkgs 4.2 |
| sidplayfp | Headless SID playback and WAV rendering, to check music without the emulator. | nixpkgs 3.2.3 |
| png2prg | Converts PNG to Koala/hires/charset/sprites with proper C64 colour handling. Overlaps `bitmap2spr` for sprites. | upstream Go (`staD020/png2prg`), 27 stars, no licence file in repo. Not in nixpkgs: `buildGoModule` |

Skipped (decision 10):

| Tool | Why optional | Source |
|---|---|---|
| sim6502 | 6502 unit tests in a DSL, with a VICE MCP backend among six. Good for regression tests of routines. Needs .NET. | upstream C#, GPL-3.0, 14 stars |
| Ghidra + ReVa | Ghidra has a 6502 processor module; ReVa is an MCP server for Ghidra. Strong xref/graph tooling but heavy, and its 6502 decompiler output is weak. Regenerator 2000 covers C64 work better. | nixpkgs `ghidra` 12.2, `ghidra-extensions.reva` 7.3.2 |
| GoatTracker | SID music editor. Only if you compose in-project. | nixpkgs 2.77 |
| Ultimate 64 MCP servers | Control real C64 Ultimate / Ultimate II+ hardware over its REST API (several implementations, e.g. `Martijn-DevRev/Ultimate64MCP`, `fechols/c64umcp`). Only with that hardware. | upstream |
| nibtools, opencbm | Real disk preservation with a ZoomFloppy (as in the talk). Only with that hardware. | nixpkgs |

Cleanup found along the way:

- `tools/exomizer.nix` builds 3.1.2, the same version as nixpkgs `exomizer`. Dropped
  (decision 11).
- cp40y uses nixpkgs `c64-debugger` (0.64.58.6). Superseded by our `retrodebugger`; handled
  when cp40y is converted.

## Architecture

```
C64 project repo (yours)
  flake.nix  -> inputs.c64-dev = this flake; devShell = c64-dev.devShells.default
  .envrc     -> use flake (creates .c64-dev/ symlinks to store paths)
  .pi/mcp.json, .pi/settings.json, AGENTS.md, justfile
       |
       +-- pi agent
             skills: retro-archaeology-skills, retrodebugger-mcp, r2000-*, c64-dev-loop (ours)
             MCP: retrodebugger (stdio, --mcp-live bridge)  -> RetroDebugger GUI you run
                  vice (http :6520)                         -> x64sc-mcp -mcpserver you run
                  regenerator2000 (http :3000 or stdio)     -> disassembly project
             bash: kickass, 64tass, acme, ca65, xa, exomizer, dali, unp64, c1541, cc1541,
                   petcat, sidplayfp, png2prg, python helpers
             docs: c64ref (grep-able local reference)
```

## Phases

### Phase 1: tools and skills in the flake

- `vice` (nixpkgs) in the dev shell: `x64sc`, `c1541`, `petcat`, `cartconv`.
- From nixpkgs: `cc65`, `acme`, `_64tass`, `xa`, `cc1541`, `exomizer`, `sidplayfp`, `jre`
  (KickAssembler), `just`, `python3.withPackages (ps: [ ps.pillow ])`. Optional: `lilypond`.
- exomizer is already done (decision 11). The dev shell uses `self.packages.exomizer`.
- `tools/c64ref.nix`: `mist64/c64ref` source tree at a pinned rev, installed under
  `$out/share/c64ref`. Export `C64REF` in the shell and mention it in the project AGENTS.md.
- `tools/retro-archaeology-skills.nix`: `fetchFromGitHub` at a pinned rev
  (`d54422f`, 2026-11-22), copy the whole tree to `$out`, `patchShebangs`.
- `tools/c64-roms.nix`: symlink farm from `${pkgs.vice}/share/vice/{C64,DRIVES}` to the four
  expected names. Export `C64_ROM_DIR` in the shell. Verify with the skill's
  `rom-tool.py verify` (hash pinned).
- `retrodebugger`: switch RetroDebugger (and a matching MTEngineSDL commit) to the `devel`
  branch for the timeline, last-access and disk/drive tools. Also install
  `docs/mcp/retrodebugger-mcp-skill.md` (plus `timeline-navigation.md`, `drive1541.md`,
  `dos-status.md` as references) as
  `$out/share/retrodebugger/skills/retrodebugger-mcp/SKILL.md` (add frontmatter in
  `postInstall`, the upstream file has none).
- `devShells.default` with all of the above.

Done (2026-11-28):

- New packages `c64ref`, `c64-roms`, `retro-archaeology-skills`, `retrodebugger-skill`, and
  `devShells.default`. Built and checked: all commands resolve in the shell,
  `rom-tool.py verify` passes against `C64_ROM_DIR` (vice 3.10), `man -w lda` works.
- Python env (Pillow, mido, py65) lives in `retro-archaeology-skills.passthru.python` and is
  listed first in the shell, because `bitmap2spr` propagates a bare `python3`. chiptunesak
  (one music example) is not in nixpkgs and is left out. lilypond left out.
- Upstream scripts have no exec bit; the derivation sets it on `*.py` files with a shebang
  so `patchShebangs` points them at the env.
- The skill is a separate derivation built from `retrodebugger.src` instead of
  `postInstall`, so it does not force a RetroDebugger rebuild. Upstream's sibling docs
  (`drive1541.md` etc., devel only) are linked by relative path from the skill, so they are
  installed next to `SKILL.md`, not under `references/`. Now built from the devel source
  (initially from master, which only had the skill file).

### Phase 1b: RetroDebugger `devel`

Done (2026-11-28) as a separate package `retrodebugger-devel`. On 2026-11-29 the master
build was dropped and the package and binary renamed to `retrodebugger`. Phase 3's
`.pi/mcp.json` uses the `retrodebugger-mcp-live` wrapper. `retrodebugger-skill` is built from
the devel source. Build notes are in `AGENTS.md` (RetroDebugger). Verified: no
missing libraries, `--mcp-headless` lists 53 tools including the devel ones. GUI and
`--mcp-live` not tested yet (Phase 5).

Original findings:

- `MTENGINE_REF` = `origin/devel`. MTEngineSDL `devel` head is `9f6d9f7` (2026-10-29),
  which matches RD devel `82a8988` (2026-11-04).
- RD `build-linux.sh` only execs `MTEngineSDL/tools/appbuild/app-build-linux.sh --app-dir`.
  That driver runs `tools/mtcaps/mtcaps.py resolve` (python3) on RD's `mtengine.caps`,
  takes a build lock, caches under `${MTENGINE_BUILD_ROOT:-$XDG_CACHE_HOME/mtengine}`, then
  runs the engine `build-linux.sh` (deps + engine) and the app cmake/make.
- RD's caps turn off llama.cpp, mbedTLS, FTXUI, ffmpeg, image codecs. So no submodules are
  needed and the build should be much shorter than master's.
- SDL3 3.4.14 and uSockets are vendored in MTEngineSDL (no nixpkgs SDL2, no separate
  uSockets derivation). libjpeg-turbo 3.2.0 is always built and downloaded with curl by
  `platform/Linux/build-jpeg.sh`: prefetch it and place it where the script looks.
- Likely shape: one derivation, unpack both trees side by side, `HOME`/`MTENGINE_BUILD_ROOT`
  in `$TMPDIR`, `patchShebangs`, run the driver (or replicate its steps), install
  `build/retrodebugger`. Check `MT_GGML_NATIVE` handling (driver forces ON on x86_64) and
  that SDL3's dlopen of X11/Wayland/PulseAudio finds libraries at runtime (needs RPATH or
  wrapper `LD_LIBRARY_PATH`).
- After it builds, `retrodebugger-skill` picks up the devel docs automatically.

### Phase 2: source-built packages

New derivations that are not in nixpkgs. Each gets a `packages.<name>` entry, goes into
the dev shell, and a README line.

- `tools/regenerator2000.nix`: `rustPlatform.buildRustPackage` from
  `ricardoquesada/regenerator2000` at tag `v1.0.0-beta0` (or newer), `cargoHash` via
  fakeHash. Check its README and docs for runtime needs (assemblers for `--verify` are on
  PATH from Phase 1).
- `tools/regenerator2000-skills.nix`: `ricardoquesada/regenerator2000-template` at a pinned
  rev, install `.agent/skills/r2000-*` to `$out/skills/`. Also read its `.mcp.json` and
  `.agent/agents/*.md` to decide which MCP mode the template uses (TUI with
  `--mcp-server` on HTTP :3000 so you and the agent share one project, or
  `--mcp-server-stdio`; stdio would be spawned at every pi session start, see pi MCP
  notes).
- `tools/unp64.nix`: build from source (`ricardoquesada/unp64` mirror, C, check its
  build system and licence). Fallback: the mirror's Linux release binary.
- `tools/png2prg.nix`: `buildGoModule` from `staD020/png2prg` at a tag, `vendorHash` via
  fakeHash. No licence file upstream: set `meta.license = lib.licenses.unfree` or check
  again before packaging.

#### vice-mcp

- `tools/vice-mcp.nix` as `pkgs.vice.overrideAttrs`: `src` = `barryw/vice-mcp` at a tag,
  add `libmicrohttpd`, add `--enable-mcp-server`. Upstream fork keeps generated
  `configure` in git, so no autogen. Expect some fiddling with the nixpkgs vice build
  (it uses an SVN tarball layout; the fork has `vice/` as a subdirectory, so set
  `sourceRoot`).
- Ship as a separate binary name or a separate package so stock `vice` stays available.
- Fallback if the build is painful: package the prebuilt Linux zip, or use vice64-mcp
  against stock VICE's binary monitor.

#### Phase 2 result (2026-11-28)

Done. All five packages build and are in the dev shell:

- `regenerator2000` 1.0.0-beta0 (`buildRustPackage`, tests pass). Pure Rust, no native
  deps. `--mcp-server-stdio` answers `tools/list`. Its `--verify` reads `KICKASS_JAR`,
  which is the only jar variable the shell exports.
- `regenerator2000-skills` (template `27d551c`): `skills/r2000-*` and `agents/` (the
  `r2000_cbm_principal_swe.md` subagent that `r2000-analyze-program` delegates to; pi has
  no subagents of that form, so the orchestrator skill may need adapting in Phase 4).
  The template's `.mcp.json` uses HTTP `http://127.0.0.1:3000/mcp` with the TUI started as
  `regenerator2000 --mcp-server <file>`, so the provisional mcp.json entry below stands.
- `unp64` 2.43 and `png2prg` 1.12: no licence upstream, marked `unfree` and allowed in the
  flake's `allowUnfreePredicate`. unp64 needed a one-line format-string patch.
- `vice-mcp` 4.0.0 (VICE 3.10 base) as `vice.overrideAttrs`, GTK3 UI. Binaries are
  renamed `*-mcp` (`x64sc-mcp`, `c1541-mcp`, ...) so stock `vice` stays usable. Checked
  under xvfb: `x64sc-mcp -mcpserver` serves streamable HTTP on :6520, 66 `vice_*` tools.
  Tool names use underscores (`vice_frame_advance`), not the dots in barryw's README.

### Phase 3: project template

`templates.default` in this flake, used with `nix flake init -t <this-flake>`:

- `flake.nix` using this flake's dev shell.
- `.envrc` + shellHook that creates `.c64-dev/retro-archaeology-skills`,
  `.c64-dev/retrodebugger-skill`, `.c64-dev/regenerator2000-skills` and `.c64-dev/c64ref`
  symlinks (store paths change on update, the symlinks are
  regenerated; `.c64-dev/` is gitignored).
- `.pi/settings.json`:
  ```json
  {
    "skills": [
      "../.c64-dev/retro-archaeology-skills/skills/6502-code-reuse",
      "../.c64-dev/retro-archaeology-skills/skills/6502-commenting",
      "../.c64-dev/retro-archaeology-skills/skills/6502-disassembly",
      "../.c64-dev/retro-archaeology-skills/skills/6502-forth-reversing",
      "../.c64-dev/retro-archaeology-skills/skills/6502-size-reduction",
      "../.c64-dev/retro-archaeology-skills/skills/c64-basic-v2-rnd-analysis",
      "../.c64-dev/retro-archaeology-skills/skills/c64-disk-preservation-cracking",
      "../.c64-dev/retro-archaeology-skills/skills/c64-graphics-extraction",
      "../.c64-dev/retro-archaeology-skills/skills/c64-music-extraction",
      "../.c64-dev/retro-archaeology-skills/skills/c64-rom-reference",
      "../.c64-dev/retro-archaeology-skills/skills/game-mechanics-reversing",
      "../.c64-dev/retro-archaeology-skills/skills/pcode-disassembly",
      "../.c64-dev/retrodebugger-skill",
      "../.c64-dev/regenerator2000-skills",
      "../skills"
    ]
  }
  ```
  `retrodebugger-windows-build` is left out on purpose. New upstream skills must be added
  here by hand when the pin is bumped.
- `.pi/mcp.json`:
  ```json
  {
    "mcpServers": {
      "retrodebugger": {
        "command": "retrodebugger-mcp-live",
        "exposure": "codemode",
        "description": "Live RetroDebugger (C64 VICE core): pause, step, breakpoints, memory, screenshots"
      },
      "vice": {
        "url": "http://127.0.0.1:6520/mcp",
        "exposure": "codemode",
        "description": "Live VICE x64sc: breakpoints, memory, VIC/SID/CIA state, input, symbols, snapshots"
      },
      "regenerator2000": {
        "url": "http://127.0.0.1:3000/mcp",
        "exposure": "codemode",
        "description": "Regenerator 2000 disassembly project: blocks, labels, comments, xrefs, export"
      }
    }
  }
  ```
  The regenerator2000 entry (URL path, HTTP vs stdio) is provisional until Phase 2 checks
  the template's `.mcp.json`.
  pi must be started inside the dev shell so `retrodebugger` resolves, or use absolute
  store paths written by the shellHook.
- `justfile` converted from cp40y's Makefile (see Reference project), with the added
  `rd`, `vice-mcp` and `r2000` (Regenerator 2000 TUI with MCP server on a given binary)
  recipes, plus `unpack` (unp64) for reverse engineering work.
- `AGENTS.md` for C64 projects: layout, which emulator to use for what, safety rules
  (never reset or load media in the emulator without asking, snapshot before patching,
  originals read-only, derived output in `analysis/`).

- README: add the user-facing parts of "How this repo is used" (new project, agent
  workflow, converting, updating) once the template exists.

#### Phase 3 result (2026-11-28)

Done. `templates.default` in `flake.nix`, files in `templates/default/`. Differences from
the plan above:

- `.c64-dev/` links: `retro-archaeology-skills`, `retrodebugger-skills` and
  `regenerator2000-skills` point at directories that contain the skill directories, so pi
  discovers each skill under its own name. `c64ref` as planned. The shellHook only runs
  when `.pi/settings.json` exists in `$PWD`, so `nix develop` elsewhere creates nothing.
- `.pi/mcp.json` uses `retrodebugger-mcp-live`. Regenerator 2000 HTTP :3000 is
  confirmed (Phase 2).
- `.envrc` is just `use flake`; nix-direnv is installed globally and already watches
  `flake.nix`/`flake.lock`.
- justfile: `debug` uses `retrodebugger` (`-wait 2500 -symbols build/main.vs
  -debuginfo build/main.dbg`), and `rd` is an alias of it. The WebSockets server is a saved
  GUI setting with no CLI flag (`RunDebuggerServerWebSockets`, port 3563), so a separate
  recipe would be identical. cp40y's `-layout 10` (c64debugger 0.64) is dropped.
  `vice-mcp` uses `x64sc-mcp ... -mcpserver -autostart` (originally with `-moncommands`,
  removed in Phase 5).
  `unpack` copies the file into `analysis/` and runs unp64 there.
- AGENTS.md: layout, recipes, emulator choice, reference locations, safety rules. The 6502
  caution section is Phase 4.

Verified in a scratch project (`--override-input c64-dev path:...`): `just build`, `disk`,
`release`, and `unpack` on the exomizer release PRG (unpacked code identical to the
original from $080e). The `.c64-dev/` links are created, and pi's own `loadSkills()` loads
all 18 skills from the template's `.pi/settings.json` with no diagnostics. Not tested:
GUI recipes and the MCP connections from pi (Phase 5).

#### Added after Phase 3 (2026-11-28)

- `c64-docs` package: Christian Bauer's VIC-II article (`share/c64-docs/vic-article.txt`,
  `C64_DOCS`, `.c64-dev/docs`, one line in the template AGENTS.md) plus the 6502 man pages.
  `c64-manpages` is removed; cp40y's `tools.c64-manpages` breaks until it is converted
  (accepted). Phase 4: point `c64-dev-loop` at the article for raster timing work.

### Phase 4: own skills

- `c64-dev-loop`: build, load into the running emulator, set breakpoints by label, check
  result with screenshot and memory reads, iterate. Raster timing checks with cycle
  counters / stopwatch for demo effects.
- `vice-mcp`: short usage guide for the vice tool set (barryw's README has the tool
  reference; condense it).
- `c64-live-helpers`: scripts from the talk's list that neither MCP server covers well:
  screen text reader, READY detector, keyboard buffer injector via memory write, D64
  create/list via `c1541`. Plus the baseline snapshot convention.
- Project AGENTS.md section on caution level for 6502 work (see talk takeaways).

#### Phase 4 result (2026-11-28)

Done. Skills live in `skills/` in this repo, packaged as `c64-dev-skills`, linked as
`.c64-dev/c64-dev-skills` and listed first in the template's `.pi/settings.json`.

- `c64-dev-loop`: build, load (VICE autostart + `vice_symbols_load`; RetroDebugger labels
  only from launch), break and inspect table for both emulators, raster timing with the VICE
  stopwatch or `retro_cpu_counters`, PAL/NTSC numbers, VIC article sections. Asks once per
  session for permission to reload `build/main.prg` after builds.
- `vice-mcp`: condensed tool reference with the real underscore names and quirks.
- `c64-live-helpers`: `screen-text.py` (screen RAM to text, screen address from
  `$DD00`/`$D018`), `petscii-keys.py` (keyboard buffer chunks for RetroDebugger, which only
  has single-key input), READY detector (`$A474`, `$E5CD`), D64 commands (c1541, cc1541),
  baseline snapshot convention.
- Template AGENTS.md: "Working on 6502 code" caution section.

Checked live (VICE under xvfb, RetroDebugger `--mcp-headless`): screen text from both
emulators, keyboard buffer typing in RetroDebugger including multi-chunk text, READY
checkpoint at `$A474`, autostart + symbols + label checkpoint + stopwatch (19654 cycles per
IRQ, one PAL frame), snapshot save/compare/load, c1541 create/list/read round trip. pi's
`loadSkills()` loads 21 skills from the template settings without diagnostics.

Findings:
- vice-mcp writes snapshots to `$XDG_CONFIG_HOME/vice/mcp_snapshots/`, shared by all
  projects. The skills tell the agent to prefix names with the project.
- `retro_memory_read` returns base64 under `result.data`.

Open: `r2000-analyze-program` delegates to a Claude/Antigravity style subagent
(`agents/r2000_cbm_principal_swe.md`), which pi does not have. The four worker skills work
on their own. Adapting the orchestrator (or using the `subagent` skill) is left until it is
used in practice.

#### Added after Phase 4 (2026-11-28)

- Template AGENTS.md: file map of c64ref (`c64io`, `c64mem`, `kernal`, `c64disasm`, `6502`).
- `c64-kb` package (bdgscotland/c64-kb v0.30.0, BSD-3, docs only, no PNGs): agent-oriented
  hardware references, pitfalls, techniques and KickAssembler recipes. Chosen for SID and
  CIA depth (references plus pitfalls: ADSR bug, 6581/8580, TOD latch order, old CIA IRQ one
  cycle late, ICR read clears all flags). Its own MCP server (Docker, Qdrant, Ollama) is
  not used.
- `c64-docs`: Bob Yannes SID interview (1996) and HVSC `SID_file_format.txt` added.
- Researched and not packaged: Lorenz CIA software model (emulator-oriented, figures
  missing), zimmers 6526/6581 datasheets (6581 scans only; 6526 covered by Mapping the
  C64), codebase64 ADSR article (covered by c64-kb), C64-Wiki pages (register level only).

### Phase 5: verification

- `pi mcp list` inside a template project with both emulators and Regenerator 2000
  running.
- Read-only readiness sequence per server (list platforms, machine state, CPU status, small
  memory read).
- retro-archaeology-skills import checks (IMPORTING-SKILLS.md section 4) and
  `rom-tool.py verify`.

#### Phase 5 result (2026-11-28)

Ran in a scratch template project (`--override-input c64-dev path:...`) with all three
servers on the template's ports, under xvfb with scratch `HOME`/`XDG_*`:

- `pi mcp list` (with `PI_CODING_AGENT_DIR` pointing at a scratch agent dir whose
  `trust.json` trusts only the scratch project): retrodebugger, vice (70 tools) and
  regenerator2000 (29 tools) all `connected` from the template's `.pi/mcp.json`.
- RetroDebugger via `--mcp-live` lists only `retro_shutdown`, `retro_reconnect`,
  `retro_transport_diagnostics` at first. The bridge connects to the GUI about 3 s later
  and sends `notifications/tools/list_changed` (54 tools). pi's MCP runtime refreshes on
  that notification (`extensions/mcp/runtime.js`), so sessions get the full set;
  `pi mcp list` just snapshots too early.
- Agent session (`pi --approve -p`, haiku, `--session-dir` in /tmp): read-only readiness
  per server passed (RetroDebugger platforms, machine state, CPU, memory; VICE ping,
  registers, memory; Regenerator 2000 binary info, region read), label lookup from
  `build/main.vs`, and all 14 C64 skills listed.
- RetroDebugger labels from `-symbols` work (`JMP loop` shown with its label).
- retro-archaeology-skills IMPORTING-SKILLS section 4: dis6502/cfg6502 example, RND domain
  and result hashes, 21/21 repository tests, `rom-tool.py verify` all OK.

Fixed: `just vice-mcp` used `-moncommands build/main.vs`. VICE then opens its monitor at
startup, so the machine stayed stopped at the reset vector, the program never autostarted
and `vice_symbols_lookup` found nothing. The recipe now only autostarts; the agent loads
labels with `vice_symbols_load` (skills and template AGENTS.md say so).

Open:
- Done: the `--mcp-live` bridge rewrote `~/.RetroDebugger/settings.dat`/`settings.hjson` and
  created `crash-reports/` (seen during the agent run), which could clobber settings of a
  running GUI. `retrodebugger-mcp-live` now starts it with `MT_SETTINGS_DIR` (MTEngineSDL's
  settings folder override) and `XDG_CACHE_HOME` (one log file per run otherwise lands in
  `~/.cache/MTEngine`) under `$XDG_RUNTIME_DIR`; the template's mcp.json uses it. Checked: bridge connects (54 tools, `retro_cpu_status`
  OK) and `~/.RetroDebugger` stays byte-identical. GUI settings stay global in
  `~/.RetroDebugger` (chosen over per-project HOME, which would also move GTK settings and
  file dialogs).
- Done: RetroDebugger reloads the last PRG/D64 from `PathPRG`/`PathD64` in `settings.dat` on
  every start, stored exactly as given on the command line. A relative `-prg build/...`
  therefore failed when RetroDebugger started elsewhere ("Error loading PRG file"). The
  template's RetroDebugger recipes now pass absolute paths via `justfile_directory()`.
- RetroDebugger's WebSockets server listens on all interfaces (`*:3563`), not 127.0.0.1,
  so the debugger is reachable from the network while it is enabled.
- `-wait 2500 -symbols ...` arguments make the VICE core inside RetroDebugger log
  "Extra arguments on command-line"; harmless, RetroDebugger parses them itself.

## Which emulator for what

| Task | RetroDebugger | VICE (vice-mcp) |
|---|---|---|
| "Who last wrote this byte", rewind | devel: `retro_memory_last_access`, `retro_timeline` | no, only future breakpoints |
| 1541 drive CPU, DOS status | devel: drive1541 tools, DOS status | disk list, sector read |
| Frame-stepped game playing | pause/continue, counters | `vice.frame.advance` |
| You watch while the agent works | Best: memory map, code map, VIC view, rewind | GTK window, less insight |
| Headless automation, scripted tests | `--mcp-headless`, fewer tools | Best: headless build, run_until, frame advance |
| Symbols by label | CLI only at launch | `vice.symbols.load` at runtime |
| Chip state (VIC/SID/CIA) | WebSocket only | MCP tools |
| Code vs data discovery | `retro_code_map` | `vice.coverage.*` |
| Snapshots used by skills (VSF) | own format | native `.vsf`, works with graphics extraction |
| Input (keys, joystick) | joystick, key | full matrix, chords, paddles |

## Open questions

None. All questions are answered under Decisions.

## Resume notes

- Next step: finish the fresh-project test run in `test-project-guide.md` (it has its own
  "Resume here" section with uncommitted work and the next steps), then convert cp40y.
  Remaining open item: RetroDebugger's WebSockets server listens on all interfaces. Do not touch `~/Projects/C64/cp40y`
  (decision 12).
- Pins found during investigation: RetroDebugger `devel` = `82a89885f37bd26d8c9be0a358b4a809e326736a`
  (2026-11-04); pick an MTEngineSDL master commit from about the same date (see AGENTS.md on
  version matching). retro-archaeology-skills = `d54422f598938166d5771ac283c8177b3b354f24`.
  vice-mcp latest release `v4.0.0`. Regenerator 2000 latest release `v1.0.0-beta0`
  (2026-11-21). c64ref, unp64 mirror, png2prg and regenerator2000-template: pin current
  default-branch HEAD (or latest tag) when packaging.
- Verified: nixpkgs `vice` ships the four ROMs the skill needs, and their SHA-256 match
  `rom_manifest.py`. Paths under `${pkgs.vice}/share/vice/`: `C64/basic-901226-01.bin`,
  `C64/kernal-901227-03.bin`, `C64/chargen-901225-01.bin`,
  `DRIVES/dos1541-325302-01+901229-05.bin`. Checked on vice 3.9 (store copy from cp40y);
  the 3.10 build from this flake's nixpkgs was not in the store, `rom-tool.py verify` in
  Phase 5 covers it.
- Verified in pi 1.6.0 `dist/core/skills.js`: symlinked skill dirs and files are followed,
  both for explicit `skills` paths and during recursive discovery. Rules that matter:
  - Recursive discovery skips entries starting with `.`, so `.c64-dev/` is only reached
    through explicit `skills` paths in `.pi/settings.json` (as planned), not by walking.
  - Ignore files are read from the scanned root downward only, so the project's
    `.gitignore` entry for `.c64-dev/` does not hide the skills.
  - A directory with `SKILL.md` stops recursion, so `references/*.md` inside a skill are
    not picked up as skills. `skills/` in retro-archaeology-skills has no loose `.md` files.
  - Pointing at `skills/` also loads `retrodebugger-windows-build`. List skill dirs
    individually to exclude it.
- Investigation clones in `/tmp/c64inv/` (rd, rd-devel, ras, mte.git = MTEngineSDL devel,
  blobless bare) are throwaway; re-fetch if gone.
- retro-archaeology-skills moved to `c64cryptoboy/retro-archaeology-skills` (the
  `davidyoud` URL 404s). c64ref pinned at `39c6119` (2026-11-28).
