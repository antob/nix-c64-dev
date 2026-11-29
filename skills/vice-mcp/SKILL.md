---
name: vice-mcp
description: Read before calling any vice_* tool (VICE MCP server, x64sc-mcp on 127.0.0.1:6520) to control and inspect a running C64; it holds the parameter formats and sequencing rules the tools do not state. Covers execution, breakpoints, memory, VIC-II/SID/CIA state, input, symbols, coverage, snapshots and cycle timing, plus the server's quirks.
---

# VICE MCP server

The server is barryw's vice-mcp fork, started by the user with `just vice-mcp`
(`x64sc-mcp -mcpserver -autostart build/main.prg`, streamable HTTP on 127.0.0.1:6520). Labels
are not preloaded: call `vice_symbols_load` with the absolute path of `build/main.vs`. Tool
names use underscores (`vice_frame_advance`); barryw's README spells them with dots.

## Conventions

- Addresses are strings: `"$d020"` or a loaded label name. A bare number is looked up as a
  symbol and fails.
- `vice_ping` returns `execution: running` or `execution: paused`. A hit checkpoint, a
  finished `vice_run_until` and `vice_execution_pause` all report `paused`; there is no
  `stopped`.
- `vice_run_until` returns at once; the machine pauses when the target or cycle limit is
  reached. A checkpoint in code that runs every frame hits within 20 ms.
- A hit checkpoint pauses the machine until `vice_execution_run`.
- Do not poll in a loop. After a run with a checkpoint or `vice_run_until`, wait briefly and
  check `vice_ping` once (a second time at most). If it still reports `running`, the target
  is not being reached: inspect the code or the checkpoint instead of polling.
- To catch an event (start-up code, a music routine, an IRQ phase), put a label checkpoint
  on it before the event happens (before `vice_autostart` or a reset with `run_after` false),
  then read state once per hit. Hundreds of timed samples can still miss the event and cost
  a lot of calls. To watch a value change over time, take a handful of samples in one
  `codemode` script with a sleep between them, not a loop of 1000 reads.
- Put dependent steps (run, wait, read) in one `codemode` script, where each `await`
  finishes before the next starts. pi runs the tool calls of one assistant message in
  parallel, so a separate `bash` sleep between them orders nothing, and a fast read can
  finish before a slower run or checkpoint call has started. codemode has no timers; wait
  with `await tools.bash({command: "sleep 0.1"})`:

  ```js
  await tools.mcp__vice__vice_run_until({address: "irq_exit"});
  await tools.bash({command: "sleep 0.1"});
  const state = await tools.mcp__vice__vice_ping({});
  const sw = await tools.mcp__vice__vice_cycles_stopwatch({action: "read"});
  ```
- Each call can take about a second when a permission guard reviews MCP calls. Prefer few
  calls: one `vice_memory_read` of a range rather than many small reads.

## Tools by task

Execution: `vice_execution_run`, `vice_execution_pause`, `vice_execution_step(count,
stepOver)`, `vice_run_until(address, cycles)`, `vice_frame_advance(frames)` (from a paused
machine), `vice_machine_reset(mode, run_after)` (ask first).

Registers and memory: `vice_registers_get/set`, `vice_memory_read(address, size,
encoding="hex", bank)` (`address` is a string: `"$dd00"` or a label; a bare number is
resolved as a symbol and fails), `vice_memory_write(address, data=[...])`, `vice_memory_fill`,
`vice_memory_search(start, end, pattern, mask)`, `vice_memory_compare(mode="ranges"|"snapshot")`,
`vice_memory_banks` (use `bank="ram"` for RAM under the ROMs).

Breakpoints: `vice_checkpoint_add(start, end, load, store, exec, stop)`,
`vice_checkpoint_set_condition`, `vice_checkpoint_set_ignore_count`, `vice_checkpoint_toggle`,
`vice_checkpoint_delete`, `vice_checkpoint_list`, `vice_watch_add` (memory access),
`vice_checkpoint_group_*` (enable/disable sets together), `vice_backtrace`.

Code: `vice_disassemble(address, count, show_symbols)`, `vice_symbols_load(path)` (VICE `.vs`
or KickAssembler format), `vice_symbols_lookup(name | address)`, `vice_coverage_start`,
`vice_coverage_stop`, `vice_coverage_read(start, end)` (which addresses executed: code vs data).

Chips: `vice_vicii_get_state`, `vice_sprite_get(sprite_number)`, `vice_sprite_inspect(sprite_number)` (ASCII
render; the parameter is `sprite_number`, not `sprite`), `vice_sid_get_state`, `vice_cia_get_state(cia)`, and the matching `*_set*` tools
(changes machine state, ask first). `vice_machine_config_get` lists chips and memory map.

Timing: `vice_cycles_stopwatch(action="reset"|"read"|"reset_and_read")`.

Display: `vice_display_screenshot(path, format)` (the file exists when the call returns; a relative
`path` resolves against VICE's working directory, the project root; view it in a later
assistant message, not in parallel with the call),
`vice_display_get_dimensions`.

Input: `vice_keyboard_type(text)` (`\n` is Return; uppercase ASCII shows as uppercase),
`vice_keyboard_petscii(data)` (raw bytes into the KERNAL buffer), `vice_keyboard_key_press`,
`vice_keyboard_matrix` and `vice_keyboard_chord` (for programs that scan the matrix
directly), `vice_keyboard_restore`, `vice_joystick_set`, `vice_joystick_tap`,
`vice_paddle_set`.

Media: `vice_autostart(path)`, `vice_disk_attach/detach(unit, path)`, `vice_disk_list(unit)`,
`vice_disk_read_sector(unit, track, sector)`. Ask before attaching or autostarting anything
other than the project's own build.

Snapshots: `vice_snapshot_save(name, description)`, `vice_snapshot_load(name)`,
`vice_snapshot_list`, `vice_snapshot_delete`.

## Quirks

- Snapshots are written to `$XDG_CONFIG_HOME/vice/mcp_snapshots/` (`~/.config/vice/...`),
  shared by all projects. Prefix names with the project name, e.g. `cp40y-baseline`.
  `.vsf` files there also work with the graphics extraction skill.
- Paths in tool arguments are opened by the VICE process. Use absolute paths.
- Labels change on every build. After `just build`, call `vice_symbols_load` again.
  Do not start VICE with `-moncommands`: it opens the monitor at startup, which stops the
  machine before autostart, and `vice_symbols_lookup` found none of those labels.
- If `vice_ping` reports `execution: paused` with PC in the KERNAL reset code
  (`$FCE2`...) and memory still shows the power-on pattern, the program never started. Ask
  the user to restart `just vice-mcp`.

## Frame-stepped play

To play or test a real-time program: pause the machine (`vice_execution_pause`), set input (`vice_joystick_set`),
`vice_frame_advance(frames=N)`, read state (memory, screenshot), decide, repeat. The program
waits for you between steps.
