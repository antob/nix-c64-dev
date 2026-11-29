# Allow rules for the emulator MCP servers declared in templates/default/.pi/mcp.json.
# Exported as PI_AUTOMODE_SETTINGS_JSON by the dev shell, so pi-automode only applies them
# in sessions started there. Read-only tools first, then pause/step/breakpoint control.
let
  vice = map (n: "mcp__vice__vice_${n}");
  retro = map (n: "mcp__retrodebugger__retro_${n}");
in
builtins.toJSON {
  permissions.allow =
    vice [
      "ping"
      "registers_get"
      "memory_read"
      "memory_banks"
      "memory_search"
      "memory_compare"
      "checkpoint_list"
      "checkpoint_group_list"
      "backtrace"
      "disassemble"
      "symbols_lookup"
      "coverage_read"
      "vicii_get_state"
      "sprite_get"
      "sprite_inspect"
      "sid_get_state"
      "cia_get_state"
      "disk_list"
      "disk_read_sector"
      "display_get_dimensions"
      "snapshot_list"
      "machine_config_get"
    ]
    ++ retro [
      "list_platforms"
      "machine_state"
      "cpu_status"
      "cpu_counters"
      "memory_read"
      "memory_last_access"
      "memory_search"
      "search_pattern"
      "disassemble"
      "code_map"
      "breakpoint_list"
      "memory_breakpoint_list"
      "watch_list"
      "segment_read"
      "input_joystick_state"
      "drive1541_state"
      "drive_dos_status"
      "disk_directory"
      "transport_diagnostics"
    ]
    ++ vice [
      "execution_run"
      "execution_pause"
      "execution_step"
      "run_until"
      "frame_advance"
      "cycles_stopwatch"
      "checkpoint_add"
      "checkpoint_delete"
      "checkpoint_toggle"
      "checkpoint_set_condition"
      "checkpoint_set_ignore_count"
      "checkpoint_group_create"
      "checkpoint_group_add"
      "checkpoint_group_toggle"
      "watch_add"
      "coverage_start"
      "coverage_stop"
    ]
    ++ retro [
      "pause"
      "continue"
      "step_instruction"
      "step_cycle"
      "step_subroutine"
      "breakpoint_add"
      "breakpoint_remove"
      "memory_breakpoint_add"
      "memory_breakpoint_remove"
      "watch_add"
      "watch_remove"
      "drive1541_pause"
      "timeline"
    ];
}
