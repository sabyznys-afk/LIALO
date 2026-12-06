---
name: performance-memory-and-profiling
description: Profiles and optimizes LIALO startup time, memory footprint, texture streaming (ResourceStreamer), OpenGL 3.3 shaders, and FPS pacing without guessing or sacrificing visual fidelity.
---

# Performance, Memory & Profiling

## When to Use
- Optimizing boot time, `WorkingSet64` / `PrivateMemorySize64`, texture streaming (`ResourceStreamer`), heavy 2.5D/3D scenes, or validating `v0.5.0` visual additions against `v0.4.2`/`v0.4.3.1` baselines.

## When NOT to Use
- Speculative micro-optimizations before measuring an actual bottleneck.

## LIALO Context & Key Files
- Lazy loading & streaming: `scripts/core/resource_streamer.gd`, `scripts/downpour_root.gd`
- Renderer baseline: Godot `4.7.2` `GL Compatibility` (`OpenGL 3.3`); `v0.4.3.1` live smoke EXE `WorkingSet64` ~`575 MB` (`v0.4.2` Lobby `775.5 FPS`, `WorkingSet64` `579.3 MB` baseline).

## Workflow
1. **Measure Before & After Equivalently:** Record exact screen state, window size (`1920×1080` / `1366×768`), renderer (`--rendering-driver opengl3`), `WorkingSet64`, frame times, and startup latency under identical conditions.
2. **Protect Lazy Initialization & Eviction:** Keep `battle_3d`, `regional_map_25d`, `pirate_ocean_map_3d`, and full card textures lazily loaded and stream per-era textures cleanly via `ResourceStreamer`.
3. **Audit Asset Dimensions & Shaders:** Check large `assets/` textures (`ai_studio_inspect.py assets`), avoid redundant per-frame `queue_redraw()` when idle, prewarm battle shaders safely, and replace expensive fullscreen effects with static alternatives when frame drops appear.
4. **Never Break OpenGL 3.3:** Test live under `--rendering-driver opengl3` rather than relying on `--headless` timings (which skip GPU rasterization).

## Decision Criteria & Quality Checklist
- [ ] Measured improvement or zero significant regression vs baseline (~`575–580 MB` live WS).
- [ ] Lazy scene boot & `ResourceStreamer` residency intact.

## Verification & Expected Output
- Run live OpenGL benchmark / 10s smoke launch under `LIALO_TEST_PROFILE_DIR` and report exact observed numbers (`MB`, `ms`, `FPS`, hardware GPU).
