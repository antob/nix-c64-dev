# AGENTS.md

Nix flake that packages C64 development tools. No application code lives here except `tools/bitmap2spr/bitmap2spr.py` and the man pages.

## Layout

- `flake.nix`: one `packages` attrset and `devShells.default`, built per system with `flake-utils.eachDefaultSystem`. Each package is `import ./path { inherit pkgs; }`. The dev shell holds every package plus the nixpkgs tools a C64 project needs.
- `tools/<name>.nix`: one derivation per tool, taking `{ pkgs }`. `tools/bitmap2spr/` is a directory because it ships its own script.
- `docs/manpages/man99/*.99`: 6502 opcode man pages (section 99), packaged by `tools/c64-docs.nix`.
- `skills/`: this repo's own agent skills (`c64-dev-loop`, `vice-mcp`, `c64-live-helpers` with stdlib-only Python scripts), packaged as `c64-dev-skills`. Tool names and behaviour in them were checked against vice-mcp 4.0.0 and RetroDebugger devel; recheck when bumping those.
- `templates/default/`: project template (`nix flake init -t`). Its `.pi/settings.json` lists skill paths under `.c64-dev/`, which the dev shell's `shellHook` links (only when `.pi/settings.json` exists in `$PWD`). Keep the link names in `flake.nix` and the paths in the template in sync. Upstream skill additions in retro-archaeology-skills must be added to that list by hand.
- `README.md`: "Provided tools" list with versions, plus user docs for the template. Update it when a tool version changes.

| Package | Source | Notes |
|---|---|---|
| `dali` | `bboxy/bitfire` tag, submodules | builds in `packer/dali`, needs `acme` |
| `exomizer` | bitbucket zip | |
| `kickassembler` | `theweb.dk/KickAssembler/KickAssembler.zip` | URL is unversioned. The hash breaks whenever upstream publishes a new release |
| `png2prg` | `staD020/png2prg` tag | `buildGoModule`, no licence upstream, so `unfree` and listed in `allowUnfreePredicate` |
| `regenerator2000` | `ricardoquesada/regenerator2000` tag | `buildRustPackage`, tests run. `--verify` calls `64tass`, `acme`, `cl65`, or `java -jar $KICKASS_JAR` |
| `regenerator2000-skills` | `ricardoquesada/regenerator2000-template` commit | `.agent/skills` to `skills/`, `.agent/agents` to `agents/` (the program skill delegates to that subagent) |
| `retrodebugger` | `slajerek/RetroDebugger` + `MTEngineSDL` + `uSockets` | see below |
| `spindle` | linusakesson.net zip | needs `xa` |
| `unp64` | `ricardoquesada/unp64` tag | make in `src/`. `log.c` patched for `-Werror=format-security`. No licence upstream, so `unfree` |
| `vice-mcp` | `barryw/vice-mcp` tag | `vice.overrideAttrs`, `sourceRoot = source/vice`, `--enable-mcp-server` with libmicrohttpd, GTK3 UI only. Every binary renamed to `<name>-mcp` (symlinks re-pointed) so stock `vice` stays in the dev shell |
| `bitmap2spr` | local Python script | Pillow |
| `c64-roms` | nixpkgs `vice` | symlink farm, `C64_ROM_DIR` |
| `c64-dev-skills` | `skills/` | copied to `$out/skills`, shebangs patched to python3. Linked as `.c64-dev/c64-dev-skills` |
| `c64-docs` | `docs/manpages/` + fetched text documents | man pages in `share/man` (`MANPATH`), texts in `share/c64-docs/` (`C64_DOCS`, `.c64-dev/docs`): VIC article, Yannes interview (HTML converted with `w3m -dump`), HVSC SID file format (CRs stripped). All three URLs are unversioned, so a hash breaks when a document is revised |
| `c64-kb` | `bdgscotland/c64-kb` tag | `docs/` only, to `share/c64-kb` (`C64_KB`, `.c64-dev/c64-kb`), without PNGs and `superpowers/`. The upstream MCP server (Docker, Qdrant, Ollama) is not packaged |
| `c64ref` | `mist64/c64ref` master commit | source tree in `share/c64ref`, `C64REF` |
| `retro-archaeology-skills` | `c64cryptoboy/retro-archaeology-skills` main commit | whole tree, scripts made executable for `patchShebangs`. `passthru.python` is the dev shell's Python |
| `retrodebugger-devel` | `slajerek/RetroDebugger` + `MTEngineSDL`, both `devel` | see below. Binary `retrodebugger-devel` |
| `retrodebugger-mcp-live` | `writeShellApplication` | runs `retrodebugger-devel --mcp-live` with `MT_SETTINGS_DIR` (MTEngineSDL's settings folder override) and `XDG_CACHE_HOME` (logs) under `$XDG_RUNTIME_DIR/retrodebugger-mcp-live`. Otherwise the bridge rewrites `~/.RetroDebugger` while a GUI may be running and adds a log file to `~/.cache/MTEngine` per pi session. Used as the template's mcp.json command |
| `retrodebugger-skill` | `retrodebugger-devel.src` | `docs/mcp/*.md` with frontmatter added and a "Notes for nix-c64-dev projects" section appended (async steps, sequencing in codemode, integer addresses, labels from `build/main.vs`). Separate so it does not rebuild RetroDebugger |

## Commands

```
nix build .#<package>          # result symlink is gitignored
nix eval --raw .#packages.x86_64-linux.<package>.name
nix flake update nixpkgs
```

`nix eval` is the cheap way to check a change.

Test the template without pushing:

```
cd $(mktemp -d) && git init -q && nix flake init -t ~/Projects/C64/nix-c64-dev && git add -A
nix develop --override-input c64-dev path:$HOME/Projects/C64/nix-c64-dev -c just build
``` Building RetroDebugger takes a long time (it compiles llama.cpp).

## Updating a fetched source

- Set the hash to `pkgs.lib.fakeHash` and build. Copy the `got:` value.
- When more than one fetcher changes in the same build, give each a distinct placeholder (`sha256-AAAA...=`, `sha256-BBBB...=`). Fixed-output fetches run in parallel, so the first mismatch reported can belong to any of them.
- Never reuse one fetcher's hash for another. `fetchFromGitHub` names every output `source`, so equal hashes resolve to the same store path and Nix silently substitutes the wrong tree. Symptom: the build looks for files that belong to the other repo.
- When changing `rev`, also reset `hash`. Otherwise the old store path is reused.

## RetroDebugger

`tools/retrodebugger.nix` builds three derivations, mirroring upstream `build-linux.sh`:

1. `usockets`: static `uSockets.a`.
2. `mtengine` (MTEngineSDL): built with cmake. The whole source and build tree are copied to `$out`, because RetroDebugger's CMakeLists expects `../MTEngineSDL/` next to it.
3. RetroDebugger: `unpackPhase` lays out `./MTEngineSDL` and `./RetroDebugger` side by side.

Things learned during the 1.0 upgrade:

- Both repos track `master` commits, not tags. `v1.0.0` references `src/Plugins/FlameTiles`, which was never committed. MTEngineSDL `v3.18` lacks `src/Embedded/Fonts`. Check upstream tags before switching back to one.
- RetroDebugger and MTEngineSDL must be from roughly the same date. RetroDebugger uses engine headers and classes (for example `CTestSuite`) that change between versions.
- MTEngineSDL needs `fetchSubmodules = true`. RetroDebugger links `libllama_cpp.a` and `libftxui.a` unconditionally, so llama.cpp and FTXUI cannot be disabled.
- MTEngineSDL `cmakeFlags`:
  - `-DMT_ENABLE_MBEDTLS=OFF`, as upstream's build script does.
  - `-DMT_GGML_NATIVE=OFF` so the build does not depend on the build machine's CPU.
  - `-DGGML_OPENMP=OFF` because RetroDebugger's link line does not include libgomp.
- Upstream uses `gcc13Stdenv`. Upstream commits mention fixes for GCC 13+, so check them when a build fails on compiler errors.
- `sysprof-capture-4 not found` warnings from pkg-config are harmless.
- Useful upstream sources: `build-linux.sh` (build order and cmake flags), `CMakeLists.txt` `target_link_libraries(retrodebugger ...)` (which engine archives are required), MTEngineSDL `.gitmodules`.

## RetroDebugger devel

`tools/retrodebugger-devel.nix` is one derivation. The devel branch uses MTEngineSDL's app-build driver instead of the master build:

- RetroDebugger `build-linux.sh` execs `MTEngineSDL/tools/appbuild/app-build-linux.sh`. It resolves capabilities from RetroDebugger's `mtengine.caps` with `tools/mtcaps/mtcaps.py`, builds the dependencies (vendored SDL3 and uSockets, libjpeg-turbo) and the engine under `MTENGINE_BUILD_ROOT`, then the app. The derivation runs the stub unchanged with `--release --logs off --symbols off`.
- `MTENGINE_REF` is `origin/devel`. Bump RetroDebugger and MTEngineSDL `devel` together.
- The capability set turns off llama.cpp, mbedTLS, FTXUI and ffmpeg, so no submodules are fetched.
- mtcaps and the driver call git for the engine revision, so `postPatch` makes both trees single-commit repos.
- libjpeg-turbo is downloaded by `platform/Linux/build-jpeg.sh`. It is prefetched and copied to `$MTENGINE_BUILD_ROOT/_deps/work/jpeg/downloads/`. Take the version and SHA-256 from that script when bumping.
- uSockets is built with `-flto`; plain `ar` from nixpkgs does not load the LTO plugin, so `build-usockets.sh` is patched to `make AR=gcc-ar`. Symptom without it: undefined `us_*` references at the final link.
- SDL3 is static with `SDL_DEPS_SHARED` on, so it dlopens X11, Wayland, PulseAudio and others. These are in `runtimeDependencies` so autoPatchelf adds them to the RPATH. SDL3's `.note.dlopen` also lists `libsteam_api.so` and `libGLES_CM.so.1`, which are ignored.
- Quick check without a window: pipe `initialize`, `notifications/initialized` and `tools/list` JSON-RPC lines into `retrodebugger-devel --mcp-headless`.
- Two patches for the `--mcp-live` bridge, which upstream starts as a full headless app: `CViewC64.cpp` skips the emulation threads in bridge mode, and MTEngineSDL's `VID_RenderLoop` sleeps 16 ms per frame when `gHeadlessMode` (headless turns vsync off and nothing else throttles the loop). Bridge CPU went from about 135 % to 5-7 %; call latency stayed at 0.1-0.2 ms. Memory stays around 2.2 GB because the emulator cores are still initialised. Measure with a per-thread sample of `/proc/<pid>/task/*/stat`.

### Testing the MCP servers without a display

- Run each GUI under its own `xvfb-run -n <display>`. Two `xvfb-run -a` started together can pick the same display, and the second program dies with the first.
- Give each program a scratch `HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and `XDG_CACHE_HOME`. vice-mcp writes snapshots to `$XDG_CONFIG_HOME/vice/mcp_snapshots/`. RetroDebugger writes settings to `$HOME/.RetroDebugger/` (or `$MT_SETTINGS_DIR`) and a log per run to `$XDG_CACHE_HOME/MTEngine/`.
- RetroDebugger's WebSockets server (needed by `--mcp-live`) is the `RunDebuggerServerWebSockets` key in `settings.hjson` in its settings folder. On a fresh home the first start overwrites the file, so start once, set it to `true`, start again.
- `pi mcp list` has no `--approve`. Use `PI_CODING_AGENT_DIR=<scratch>` with a `trust.json` of `{"<project>": true}`. `pi --approve mcp list` is parsed as a prompt and starts a session.
- Kill background test processes by PID; `setsid` forks, so `$!` is not the process group.

### Runtime crash: nixpkgs vs host Mesa

If `retrodebugger` segfaults at startup in `CSlrMutex::Lock` / `VID_PostImageBinding`, `SDL_CreateWindow` returned NULL. RetroDebugger does not check for that. The usual cause is a stale `flake.lock`: the flake's libgbm and glibc are older than the host's Mesa in `/run/opengl-driver`, so EGL fails to initialize. Fix with `nix flake update nixpkgs`. `LD_PRELOAD` of the host libgbm does not work because the glibc versions differ.

To debug: `coredumpctl info <pid>` for the stack, then gdb (`nix shell nixpkgs#gdb`) on `result/bin/.retrodebugger-wrapped`. Settings live in `~/.RetroDebugger/`. Use `HOME=/tmp/...` to rule them out.

## Conventions

- Conventional Commits (`feat:`, `fix:`, `chore:`).
- Nix files use nixfmt (RFC style) formatting.
- Comments only for non-obvious reasons, such as why a rev is not a tag.
