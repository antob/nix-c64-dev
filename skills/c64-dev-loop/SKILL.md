---
name: c64-dev-loop
description: Build, load and debug the project's KickAssembler program in a running emulator (RetroDebugger or VICE over MCP). Break on labels, inspect registers, memory and the screen, and measure raster timing in cycles. Use when writing or fixing C64 code in a project made from the nix-c64-dev template.
---

# C64 development loop

Edit, build, load into the running emulator, check, repeat. The user starts the emulator
(`just debug` for RetroDebugger, `just vice-mcp` for VICE). If its MCP server is
disconnected, ask the user to start it; do not launch GUI programs yourself.

At the start of a session, ask once whether you may reload `build/main.prg` into the
emulator after each build. Reloading anything else, resets and media changes still need
asking each time.

## Build

`just build` runs KickAssembler and writes `build/main.prg`, `build/main.dbg` (RetroDebugger
debug info) and `build/main.vs` (VICE labels, `al C:0834 .irq`). Errors name the file and
line; fix them before loading anything.

A label's address, for either emulator: `grep -w '\.irq' build/main.vs`.

## Load

VICE (`vice` MCP):
1. `vice_autostart` with the absolute path of `build/main.prg`.
2. `vice_symbols_load` with the absolute path of `build/main.vs`. Load again after every
   build, addresses move.
3. Addresses in `vice_checkpoint_add`, `vice_memory_read`, `vice_disassemble` and
   `vice_run_until` accept label names directly.

RetroDebugger (`retrodebugger` MCP):
- Labels and debug info come only from the command line at launch (`just debug`). There is
  no MCP tool to reload them.
- `retro_load` with the absolute PRG path reloads the code, but labels stay from the launch.
  If addresses changed, ask the user to restart `just debug`, and take addresses from
  `build/main.vs` meanwhile.
- Addresses are integers (`0x0834` in code, 2100 in JSON).

## Break and inspect

| Task | VICE | RetroDebugger |
|---|---|---|
| Break at code | `vice_checkpoint_add(start="irq")` | `retro_breakpoint_add(address)` |
| Break on memory access | `vice_watch_add` | `retro_memory_breakpoint_add` |
| Resume / step | `vice_execution_run`, `vice_execution_step` | `retro_continue`, `retro_step_instruction`, `retro_step_subroutine` |
| Registers | `vice_registers_get` | `retro_cpu_status` |
| Memory | `vice_memory_read(encoding="hex")` | `retro_memory_read` (base64 in `result.data`) |
| Disassembly | `vice_disassemble(show_symbols=true)` | `retro_disassemble(includeLabels=true)` |
| Screen | `vice_display_screenshot(path=...)` | `retro_screenshot(savePath=...)` |

Save screenshots under `build/` and view the PNG in a later step, not in parallel with the
screenshot call. For text on screen, reading screen RAM and
rendering it with the `c64-live-helpers` skill's `screen-text.py` is cheaper than an image.

A hit checkpoint pauses the machine (`vice_ping` reports `paused`). Resume explicitly when
done inspecting. Do not poll emulator state in loops: each MCP call can take about a second
when a permission guard reviews it. Catch an event with a label breakpoint set before it
happens, then read once.

Sequence dependent emulator calls (for either emulator) inside one `codemode` script, not as
separate tool calls in one turn: pi runs those in parallel, so a read can overtake the run
or breakpoint call before it. Wait inside the script with
`await tools.bash({command: "sleep 0.1"})`. The `vice-mcp` skill has an example.

## Raster timing

Measure, do not estimate by counting cycles by hand when the emulator is available.

VICE, in one `codemode` script: pause at the start label (checkpoint or `vice_run_until`),
`vice_cycles_stopwatch(action="reset")`, `vice_run_until(address="end_label")`, a short
`sleep`, check once that `vice_ping` reports `paused`, then
`vice_cycles_stopwatch(action="read")`. Measured on
the template's IRQ: two consecutive entries 19654 cycles apart, one PAL frame give or take
interrupt jitter.

RetroDebugger: `retro_cpu_counters` before and after (cycle, instruction and frame counters).

Reference numbers:

| | Cycles/line | Lines | Cycles/frame |
|---|---|---|---|
| PAL (6569) | 63 | 312 | 19656 |
| NTSC (6567R8) | 65 | 263 | 17095 |

CPU cycles left per PAL line (from Pasi Ojala's "Missing Cycles"):

| Line | Cycles |
|---|---|
| Normal, no sprites | 63 |
| Normal, 4 sprites | 48-51 |
| Normal, 8 sprites | 46-49 |
| Bad line, no sprites | 23 |
| Bad line, 8 sprites | 4-7 |

The ranges come from BA: the VIC pulls it low 3 cycles before it needs the bus, and how
many of those 3 the CPU can still use depends on the instruction it is in.

- Use sprites in order from 0 without gaps in timing-critical code. BA stays low between
  consecutive sprite fetches, so disabling a sprite in the middle gives no cycles back:
  with all eight on, turning off sprite 4, or 1, 3 and 5, saves nothing.
- A sprite can stabilise a raster interrupt: place it so its fetches fall at the start of
  the IRQ routine and put an `INC`/`DEC abs` there. If the CPU is early it waits for the
  bus, if late it finishes the instruction's internal cycles, which absorbs the 2-7 cycle
  entry jitter. Ojala only tested `INC`/`DEC`; verify the result with the stopwatch.

For the exact rules read `$C64_DOCS/vic-article.txt` (Christian Bauer's VIC-II article). Grep its
contents first; the relevant sections are 3.5 (bad lines), 3.6.3 (timing of a raster line),
3.8.1 (sprite memory access), 3.12 (VIC interrupts) and 3.14 (effects: FLD, FLI,
linecrunch, VSP, hyperscreen, sprite stretching).

## Other references

- `$C64_KB/pitfalls/raster-and-badline.md`, `sprite.md`, `cia.md`: known timing and interrupt traps. `$C64_KB/recipes/kickassembler/`: working listings for common effects.
- `$C64REF`: ROM disassemblies, memory map, KERNAL API, I/O registers (plain text, grep it).
- `man -s 99 <opcode>`: 6502 opcode pages.
