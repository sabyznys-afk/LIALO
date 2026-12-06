---
name: godot-gdscript-engineering
description: Guides Godot 4.7.2 GDScript development in LIALO across signals, nodes, shaders, input handling, and scene wiring while keeping compatibility with headless CI and OpenGL 3.3.
---

# Godot 4.7.2 & GDScript Engineering

## When to Use
- Writing, modifying, or reviewing `.gd` scripts, `.tscn` scenes, or `.gdshader` shaders in LIALO.
- Navigating signals, autoloads (`GameEvents`, `GameAudio`), input actions (`project.godot`), or modular battle/campaign classes.

## When NOT to Use
- Pure JSON translation edits (`localization-and-accessibility`) or standalone art/audio asset creation.

## LIALO Context & Key Files
- Complete codebase index: [`references/lialo-codebase-map.md`](./references/lialo-codebase-map.md)
- Engine binary: `Godot_v4.7.2-stable_win64_console.exe` (local Godot `4.7.2.stable` console executable on `PATH` or your machine's install path)
- Root coordinator: `scripts/downpour_root.gd`, tabletop scene: `scripts/battle_table_3d.gd`

## Workflow
1. **Locate Exact Targets:** Use indexed searches (`Select-String` / `rg -n`) rather than reading huge files wholly (`battle_table_3d.gd` is ~21k lines; `downpour_root.gd` is ~9k lines). Read small targeted line slices.
2. **Check Type Safety:** Annotate function parameters/returns cleanly. When accessing untyped `Dictionary.get(...)` or untyped `Node` properties, declare explicit types (`var ok: bool = ...`) rather than `:=`.
3. **Protect Headless & OpenGL 3.3:** Avoid `await RenderingServer.frame_post_draw` in headless paths; guard viewport shader changes against dummy renderer nulls; isolate tests via `LIALO_TEST_PROFILE_DIR`.
4. **Refresh Class Cache When Adding `class_name`:** Run `Godot --headless --import` if new `class_name` scripts aren't yet in `.godot/global_script_class_cache.cfg`.
5. **Preserve Existing Contracts:** Keep signals and public method signatures backward-compatible with `tools/verify_*.gd`.

## Decision Criteria & Quality Checklist
- [ ] Zero parse errors or runtime `SCRIPT ERROR` lines under headless Godot.
- [ ] Lambdas capture mutable array/dict wrappers instead of reassigning primitive `int` locals.
- [ ] Input actions respect `project.godot` mappings (`lialo_play`, `lialo_stage`, `lialo_draw`, etc.).

## Verification & Expected Output
- Run headless Godot on affected `tools/verify_*.gd` suites (always including `NotificationTimeoutSeconds <= 120` and `LIALO_TEST_PROFILE_DIR`).
- Report exact line/symbol changes and observed pass/fail outputs.
