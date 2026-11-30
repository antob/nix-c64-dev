---
name: c64-live-helpers
description: Helpers for live C64 sessions in RetroDebugger or VICE. Read screen text from screen RAM, type text through the KERNAL keyboard buffer, detect the BASIC READY prompt with a breakpoint, create and list D64 images, and keep a baseline snapshot between experiments.
---

# C64 live helpers

Scripts are in `scripts/` next to this file. They use only the Python standard library and
can be run directly or with `python3`.

## Screen text

Reading 1000 bytes of screen RAM and rendering them is cheaper and more exact than a
screenshot when you only need text.

1. Find screen RAM: read `$DD00` and `$D018`, then
   `scripts/screen-text.py --where --dd00 97 --d018 15` (hex values) prints the address and
   the active charset. The default screen is `$0400`.
2. Read 1000 bytes there: `vice_memory_read(address, size=1000, encoding="hex")` gives
   `data_hex`; `retro_memory_read(address, length=1000)` gives base64 in `result.data`.
3. Render: `scripts/screen-text.py --hex <data_hex>` or `--b64 <data>`. Add `--d018 <hex>`
   or `--lower` for the lowercase charset and `--reverse` to mark reversed cells.

PETSCII graphics characters print as `·`. Custom charsets are not decoded; the output is
then only meaningful for the parts that use ROM-like codes.

## Typing text

VICE: `vice_keyboard_type(text="load\"*\",8,1\n")`.

RetroDebugger has no text tool, only single keys. Write the KERNAL keyboard buffer instead:

```
scripts/petscii-keys.py 'load"*",8,1{return}'
```

Each output line is one chunk of at most 10 characters. For each chunk, write `data` to
`$0277` and then `count` to `$00C6` (`retro_memory_write` takes the `b64` fields), then wait
until `$C6` reads 0 before the next chunk. Tokens: `{return}`, `{clr}`, `{home}`, `{del}`,
cursor keys, `{f1}`..`{f8}`, `{stop}`. Lowercase and uppercase ASCII both type unshifted
letters; `--raw` maps uppercase to shifted PETSCII.

This works only while the KERNAL keyboard routine runs (BASIC, most loaders). Programs that
scan the keyboard matrix themselves need `vice_keyboard_matrix` or `retro_input_key`.

## READY prompt detector

Use a breakpoint instead of screenshots to know when BASIC is back at the prompt (after a
load, `RUN` ending, or an error):

- `$A474`: BASIC is about to print `READY.` Checked in VICE: a checkpoint there stops right
  after a typed command finishes.
- `$E5CD`: the KERNAL is waiting for a key (buffer empty loop). Also hit inside `INPUT`.

VICE: `vice_checkpoint_add(start="$a474")`, then check `vice_ping` for `execution: paused`
(not in a tight loop; a load can take seconds, so wait between checks with
`await tools.bash({command: "sleep 1"})` inside one `codemode` script).
RetroDebugger: `retro_breakpoint_add(address=42100)`, then `retro_machine_state(platform="c64")`. Remove the
breakpoint afterwards; it stops every later `READY.` too.

## D64 images

```
c1541 -format "name,id" d64 out.d64 -write build/main.prg name   # create with one file
c1541 -attach out.d64 -write other.prg other                     # add a file
c1541 -attach out.d64 -list                                      # directory
c1541 -attach out.d64 -read name extracted.prg                   # extract
cc1541 -n "name" -f name -w build/main.prg out.d64               # what just disk does
```

For a disk already attached in the emulator: `vice_disk_list(unit=8)` or
`retro_disk_directory`. Never write to images in `originals/`; copy them to `analysis/` first.

## Baseline snapshot

Long loads and setup are slow over MCP. Once the program is in the state you want to
experiment from (loaded, past the intro, at the level), save a baseline and restore it
before each experiment instead of reloading.

- VICE: `vice_snapshot_save(name="<project>-baseline", description=...)`, restore with
  `vice_snapshot_load`. Snapshots are shared across projects in
  `~/.config/vice/mcp_snapshots/`, hence the project prefix.
  `vice_memory_compare(mode="snapshot", snapshot_name=..., start, end)` lists the bytes an
  experiment changed.
- RetroDebugger: `retro_snapshot_save(path=<absolute path under analysis/snapshots/>)` and
  `retro_snapshot_load(path)`, or quick slots 1-9 (`retro_snapshot_quick_save(slot)`), which
  the user also sees in the UI.

Tell the user which baseline you saved and what state it holds.
