---
trigger: glob
description: "Apply when reading, writing, or reviewing GDScript, scenes, resources, or shaders in LIALO."
globs: "*.gd, *.tscn, *.tres, *.gdshader"
---

# Godot 4.7.2 & GDScript Standards

1. **Typing Discipline:** Type parameters, returns, and member variables explicitly; avoid `:=` inference against untyped `Variant` expressions (`Dictionary.get(...)` or untyped node properties).
2. **OpenGL 3.3 Compatibility (`GL Compatibility`):** Shaders (`shaders/*.gdshader`) and 3D materials must run cleanly under `gl_compatibility`. Do not rely on Vulkan-only rendering features or `await RenderingServer.frame_post_draw` in `--headless` runs.
3. **UI Input & Focus Safety:**
   - Modals must set `_root.mouse_filter = Control.MOUSE_FILTER_IGNORE` immediately on `close_modal()` before fade tweens finish.
   - Non-interactive tutorial strips and overlays must use `Control.MOUSE_FILTER_PASS` or `MOUSE_FILTER_IGNORE` so table clicks remain unblocked.
4. **No Closure Integer Traps:** In GDScript 4 lambdas connecting signals/callbacks inside loops or tests, mutate wrapped arrays/dicts (`var count := [0]`) rather than reassigning captured primitive `int` locals.
5. **Modular Additions:** Keep new standalone features cleanly modularized under `scripts/battle/`, `scripts/campaign/`, `scripts/core/`, `scripts/mp/`, or `scripts/ui/` rather than expanding monolithic coordinator scripts unnecessarily.
