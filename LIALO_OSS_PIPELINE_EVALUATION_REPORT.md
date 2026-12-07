# LIALO — Open-Source Performance & Art Pipeline Evaluation Report (20 Repositories)

**Target Project:** **LIALO** (`D:\downpour-godot`, Godot `4.7.2.stable`, `GL Compatibility` / OpenGL 3.3, Windows x64 Desktop)  
**Art Direction:** Central European Woodcut Renaissance (aged rag parchment, engraved `#120D08` ink, hand-painted wood, tarnished bronze, `1px` cross-hatching, `2700K–3200K` candlelight)  
**Date:** 2026-12-07  
**Scope:** Research and low-risk Proof-of-Concept (PoC) evaluation only — zero original assets, shaders, or `project.godot` settings modified; Playtest Polish Sprint remains primary.

---

## 1. Executive Summary & Recommended Shortlist (4 Candidates)

Out of the 20 evaluated repositories, **4 tools** offer high practical value for LIALO with minimal setup or integration risk, without replacing LIALO's existing `toon_style.gd`, `character_25d_lit_puppet.gdshader`, or Blender `5.3` pipelines:

| # | Repository | Domain | License | Why Shortlisted for LIALO |
| :---: | :--- | :--- | :--- | :--- |
| **1** | [`nodlag/profily`](https://github.com/nodlag/profily) | Performance Monitor | `MIT` | Pure typed GDScript (`Godot 4.6+`), zero native DLLs; gives instant in-game FPS, frame-time, draw-call, and VRAM overlay during Playtest Polish Sprint. |
| **2** | [`donmccurdy/glTF-Transform`](https://github.com/donmccurdy/glTF-Transform) | GLB Asset Optimization | `MIT` | Runs via existing local `Node.js` CLI; **PoC verified** `-16.0%` lossless GLB reduction (`weld` + `prune`) that loads cleanly (`ERR=0`) in Godot `4.7.2`. |
| **3** | [`KDE/krita`](https://github.com/KDE/krita) | 2D Painting & Ink | `GPL-3.0` | **Already installed locally** (`C:\Program Files\Krita (x64)`); best-in-class brush engine for `1px` woodcut cross-hatching, parchment washes, and `768×1024` 4-layer `2.5D` character painting. |
| **4** | [`RodZill4/material-maker`](https://github.com/RodZill4/material-maker) | Procedural Textures | `MIT` | Built on Godot Engine; ideal for generating tileable tarnished bronze, hand-painted wood grain, and aged rag parchment maps without Blender node bloat. |

*(Optional diagnostic escalation if GPU-driver hitches appear on target hardware: [`baldurk/renderdoc`](https://github.com/baldurk/renderdoc) (`MIT`) for single-frame OpenGL 3.3 draw-call/shader inspection.)*

---

## 2. Full 20-Repository Evaluation Matrix

### A. Performance & Asset Optimization (1–10)

| # | Project | What It Does | Stars / Last Push | License | Godot 4.7.2 & Windows Compatibility | Complexity | Verdict & LIALO Relevance |
| :---: | :--- | :--- | :---: | :---: | :--- | :---: | :--- |
| **1** | [`nodlag/profily`](https://github.com/nodlag/profily) | Lightweight pure-GDScript FPS, frame-time, RAM/VRAM, draw-call & scene stats overlay (port of Unity Graphy). | `26` · `2026-08-01` | `MIT` | **High** (`Godot 4.6+`, 100% typed GDScript, Windows x64) | **Low** (drop-in addon) | **SHORTLIST.** Ideal for Playtest Polish Sprint to spot frame spikes on first card draw/place in live builds. |
| **2** | [`CXWorld/CapFrameX`](https://github.com/CXWorld/CapFrameX) | Windows frametime capture, 1%/0.1% low analysis & overlay wrapper around PresentMon. | `1,430` · `2026-12-07` | `MIT` | **High** (Windows external profiler; hooks DX/Vulkan/OpenGL desktop EXEs) | **Low–Med** (Windows installer) | **DEFER / OPTIONAL.** Useful for final `LIALO.exe` 1%/0.1% low release checks, but redundant with Godot's internal frame-time metrics during active GDScript polish. |
| **3** | [`GameTechDev/PresentMon`](https://github.com/GameTechDev/PresentMon) | Low-level Windows ETW swapchain frame-presentation & latency capture CLI/SDK. | `2,738` · `2026-12-05` | `MIT` | **High** (Windows 10/11 external CLI) | **Med** | **REJECT (Redundant).** CapFrameX wraps PresentMon with UI; LIALO already has `benchmark_gpu_fps.gd` + Godot frame timers. |
| **4** | [`wolfpld/tracy`](https://github.com/wolfpld/tracy) | Nanosecond C++ hybrid frame & sampling profiler. | `17,238` · `2026-12-04` | `3-Clause BSD` | **Low–Med** (requires custom Godot C++ engine/GDExtension build for deep zones) | **High** | **REJECT.** Recompiling Godot `4.7.2` C++ with Tracy instrumentation is disproportionate for a GDScript card game. |
| **5** | [`baldurk/renderdoc`](https://github.com/baldurk/renderdoc) | Standalone graphics frame debugger (captures draw calls, shader compiles, textures). | `11,399` · `2026-12-07` | `MIT` | **High** (supports Windows OpenGL 3.3 Core / Compatibility captures) | **Med** (external GUI/CLI) | **KEEP AS ON-DEMAND DIAGNOSTIC.** Best tool if we ever need to inspect a GPU draw-call spike or shader state in `GL Compatibility`. |
| **6** | [`zeux/meshoptimizer`](https://github.com/zeux/meshoptimizer) | C++ vertex cache, overdraw & mesh compression library (`gltfpack`). | `9,195` · `2026-12-04` | `MIT` | **Med** (C++ library; `EXT_meshopt_compression` unsupported in Godot `4.7.2` GLTFDocument) | **Med–High** | **REJECT (Superseded).** `glTF-Transform` wraps meshoptimizer + full glTF inspection in one Node.js CLI we already have. |
| **7** | [`donmccurdy/glTF-Transform`](https://github.com/donmccurdy/glTF-Transform) | TypeScript/Node.js glTF 2.0 SDK & CLI for inspection, welding, pruning & optimization. | `2,126` · `2026-11-30` | `MIT` | **High** (with caveat: avoid `--compress meshopt` / `KHR_mesh_quantization` for Godot `4.7.2`) | **Low** (`npx` / Node.js) | **SHORTLIST (PoC Verified).** Great for auditing/trimming LIALO's `.glb` models in Phase 9. |
| **8** | [`KhronosGroup/glTF-Validator`](https://github.com/KhronosGroup/glTF-Validator) | Official Khronos glTF 2.0 schema & geometry validator (Dart). | `489` · `2026-11-24` | `Apache-2.0` | **High** (standalone CLI binary; npm package has no CLI bin) | **Low–Med** | **REJECT (Redundant).** `glTF-Transform inspect` + Godot `GLTFDocument` load check already validate LIALO `.glb`s directly. |
| **9** | [`KhronosGroup/KTX-Software`](https://github.com/KhronosGroup/KTX-Software) | Khronos KTX2 / Basis Universal GPU texture container tools (`toktx`). | `1,423` · `2026-12-05` | `Apache-2.0` | **Med** (LIALO loads PNGs via `ImageTexture` & `ResourceStreamer` + Godot VRAM import) | **Med–High** | **REJECT.** LIALO's `25d_multi` & card pipeline loads `.png` directly at runtime (`_load_raw_tex_2d`); switching to KTX2 adds complexity without solving card-draw lag. |
| **10** | [`godot-jolt/godot-jolt`](https://github.com/godot-jolt/godot-jolt) | GDExtension replacing Godot Physics 3D with Jolt Physics. | `2,608` · `2026-03-16` | `MIT` | **High** (Godot 4.x GDExtension, Windows x64) | **Low** | **REJECT.** LIALO is a turn-based card game using `Area3D` raycasts & `Tween`s, not 3D rigid-body simulation. Zero benefit. |

### B. Art, Materials & Animation (11–20)

| # | Project | What It Does | Stars / Last Push | License | Godot 4.7.2 & Windows Compatibility | Complexity | Verdict & LIALO Relevance |
| :---: | :--- | :--- | :---: | :---: | :--- | :---: | :--- |
| **11** | [`gdquest-demos/godot-shaders`](https://github.com/gdquest-demos/godot-shaders) | Open-source Godot 2D/3D shader library & demos (dissolve, outline, shockwave, stylized fire). | `4,260` · `2026-11-19` | `MIT` (code) / `CC-BY-4.0` (assets) | **Med** (some demos target Forward+ vs `GL Compatibility`) | **Low** | **REFERENCE ONLY.** LIALO already has bespoke woodcut/outline/VFX shaders (`character_25d_lit_puppet.gdshader`, `handdrawn_outline_3d.gdshader`). Do not replace them. |
| **12** | [`RodZill4/material-maker`](https://github.com/RodZill4/material-maker) | Godot-based procedural texture & PBR material graph authoring + 3D painting tool. | `6,409` · `2026-12-05` | `MIT` | **High** (Windows native binary, built on Godot Engine) | **Low** | **SHORTLIST.** Ideal for procedural aged parchment, hand-painted wood planks, and tarnished bronze patina textures. |
| **13** | [`Aalzard/subcraft`](https://github.com/Aalzard/subcraft) | Rust-based open-source 3D PBR texture painting & baking app (Substance Painter alternative). | `471` · `2026-12-05` | `Apache-2.0` | **High** (Windows release binaries) | **Med** | **REJECT (Redundant).** LIALO uses Blender `5.3` + `toon_style.gd` triplanar woodcut shaders; Subcraft's PBR workflow is heavier than needed. |
| **14** | [`storytold/texturecraft`](https://github.com/storytold/texturecraft) | Pure-Rust 3D texture painting application (early active development). | `864` · `2026-12-07` | `Apache-2.0` | **Med** (rapidly evolving Rust app) | **Med** | **REJECT (Redundant).** Overlaps with Blender texture paint & Material Maker; less mature for LIALO's 2D/2.5D woodcut pipeline. |
| **15** | [`blender/blender`](https://github.com/blender/blender) | Full 3D modeling, sculpting, rigging, animation & rendering suite. | `23,204` · `2026-12-07` | `GPL-3.0` | **High** (LIALO already exports GLBs from Blender `5.3.43`) | **High** (already in pipeline) | **ALREADY IN USE (Not New).** Keep for 3D props/VFX GLB authoring (`scripts/blender_generate_*.py`); do not re-evaluate as a new tool. |
| **16** | [`KDE/krita`](https://github.com/KDE/krita) | Professional open-source 2D digital painting, ink illustration & layered PSD/PNG editor. | `10,893` · `2026-12-07` | `GPL-3.0` | **High** (**Already installed** at `C:\Program Files\Krita (x64)`) | **Zero** (installed) | **SHORTLIST.** Best tool for hand-inked `1px` cross-hatching, parchment washes, and editing `768×1024` 4-layer `2.5D` character sheets. |
| **17** | [`GNOME/gimp`](https://github.com/GNOME/gimp) | General-purpose open-source raster image editor (3.x series). | `6,646` · `2026-12-07` | `GPL-3.0` | **High** (Windows native) | **Low** | **REJECT (Redundant).** Krita is already installed and far superior for painterly ink, brushes, and pressure-sensitive woodcut touchups. |
| **18** | [`Orama-Interactive/Pixelorama`](https://github.com/Orama-Interactive/Pixelorama) | Godot-built open-source pixel art & sprite-sheet editor. | `11,323` · `2026-12-07` | `MIT` | **High** (Windows native, GDScript) | **Low** | **REJECT.** LIALO's art direction is high-res (`540×810` / `768×1024` / `1024×1024`) woodcut engraving, not pixel art. |
| **19** | [`LibreSprite/LibreSprite`](https://github.com/LibreSprite/LibreSprite) | GPLv2 fork of Aseprite for pixel-art sprite animation. | `8,937` · `2026-11-21` | `GPL-2.0` | **High** (Windows native) | **Low** | **REJECT.** Same mismatch as Pixelorama — LIALO does not use pixel art. |
| **20** | [`JannisX11/blockbench`](https://github.com/JannisX11/blockbench) | Low-poly / voxel-style 3D model & texture editor. | `6,311` · `2026-12-07` | `GPL-3.0` | **High** (Windows native / web) | **Low** | **REJECT.** LIALO uses sculpted/beveled Blender `5.3` meshes with woodcut shaders, not blocky low-poly/voxel geometry. |

---

## 3. Practical Proof-of-Concept Results (Low-Risk, Isolated Scratch)

All PoC tests ran in `D:\mr-mak-workspace\.cache\oss-eval-poc\` using isolated `LIALO_TEST_PROFILE_DIR` and sample copies only.

### PoC 1 — Repeatable Baseline: First-Game Card Draw & Place Lag (`OpenGL 3.3`, `1366×768`)
Executed [`bench_card_lag.gd`](file:///D:/mr-mak-workspace/.cache/oss-eval-poc/bench_card_lag.gd) twice back-to-back on `NVIDIA GeForce RTX 4060` (`OpenGL 3.3.0`):

| Metric | Run 1 (Cold) | Run 2 (OS-Cached) | Observation |
| :--- | :---: | :---: | :--- |
| **Battle Init (18 frames)** | `9,992.91 ms` (max frame `406.99 ms`) | `3,763.25 ms` (max frame `359.95 ms`) | Main hitch is initial 3D scene/texture/shader setup on battle entry. |
| **First Card Draw (8 frames)** | `64.86 ms` (`8.10 ms` avg / `9.31 ms` max) | `65.17 ms` (`8.14 ms` avg / `10.16 ms` max) | Repeatable ~8.1 ms/frame baseline. |
| **First Card Place (12 frames)** | `102.12 ms` (`8.42 ms` avg / `14.77 ms` max) | `103.34 ms` (`8.51 ms` avg / `17.37 ms` max) | Slight max-frame bump (`14.77–17.37 ms`) on first discard/VFX spawn. |
| **Warm Draw (8 frames)** | `13.48 ms` avg / `41.90 ms` max | `10.80 ms` avg / `17.18 ms` max | Hand rebuild spike visible when card count triggers full hand mesh rebuild. |
| **Warm Place (12 frames)** | `8.06 ms` avg / `11.64 ms` max | `9.53 ms` avg / `25.60 ms` max | Repeatable baseline established for Playtest Polish Sprint comparisons. |

> **Architectural Note:** In `scripts/battle_table_3d.gd:12879`, `_prewarm_battle_shaders_and_fx()` skips prewarming when `--script` is active and places `ShaderPrewarmRig` off-screen at `Vector3(0.0, -24.0, 0.0)`. Pairing `nodlag/profily` in live non-`--script` playtests will show whether off-screen `ShaderPrewarmRig` is frustum-culled by OpenGL before first VFX draw.

### PoC 2 — `donmccurdy/glTF-Transform` on Sample Copy of `boss_caesar.glb`
Tested on a scratch copy (`boss_caesar_sample.glb`, `233,148 B`, `21` meshes, `6,494` upload vertices):
- **Caveat Discovered (`--compress meshopt`):** `npx @gltf-transform/cli optimize ... --compress meshopt` shrank the file by **92.8%** (`233,148 B -> 16,852 B`), **but Godot `4.7.2` `GLTFDocument` rejected it** with `ERR_PARSE_ERROR (43)` because `EXT_meshopt_compression` and `KHR_mesh_quantization` are not supported by Godot's built-in `GLTFDocument`.
- **Godot-Safe Lossless Path (`weld` + `prune`):** Running `weld` + `prune` without `meshopt`/`quantize` reduced `boss_caesar_sample.glb` from **`233,148 B` -> `195,944 B` (`-16.0%`)** and loaded cleanly in Godot `4.7.2` (`GODOT_GLTF_LOAD_SAFE_ERR=0`, `meshes=21`).

---

## 4. Next Steps (Without Derailing Playtest Polish Sprint)

1. **Keep Playtest Polish Sprint #1:** Do not turn this evaluation into a large tool-integration project.
2. **Optional 10-minute Sprint Aid:** If needed during Playtest Polish, drop `nodlag/profily` (`MIT`) into `addons/profily/` behind `--dev` so human testers can see live frame-time spikes on first-game card draw/place.
3. **Art Polish (Phases 1–4):** Use already-installed **Krita** for `1px` woodcut cross-hatching & `2.5D` layer touchups, **Material Maker** for tileable tarnished bronze / parchment / wood textures, and Mr. Mak's **✦ Edit with AI** workbench for rapid non-destructive style exploration.
4. **Phase 9 Packaging:** Apply `glTF-Transform` (`weld` + `prune`, never `--compress meshopt`) to trim `.glb` bloat before `v0.5.0` `.pck` export.
