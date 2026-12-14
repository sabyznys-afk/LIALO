# LIALO Pre-Merge Executive Repair Report (`feat/campaign-overhaul-renaissance`)

**Date:** 2026-12-13  
**Branch:** `feat/campaign-overhaul-renaissance` (PR #5 base `5b1be28`, PR #6 gallery base `aa905ea`, `main` untouched at `600325c`)  
**Engine / GPU Test Rig:** Godot `4.7.2.stable`, `GL Compatibility / OpenGL 3.3`, Windows x64, `NVIDIA GeForce RTX 4060` (`610.88`)  
**Evidence Separation:** Strict distinction between **Implemented**, **Automated Tested (headless)**, **Visually Inspected (OpenGL 3.3 PNGs read via tool)**, **Interactively Tested**, **Human Tested** (*none yet — owner playtest pending*), and **Unverified**.

---

## 1. Executive Summary

All six pre-merge repair tracks requested for `feat/campaign-overhaul-renaissance` were implemented, verified across Godot headless suites and dual-resolution (`1366×768` & `1920×1080`) OpenGL 3.3 GPU captures, and cleaned of generated knowledge-graph PR noise:

| Repair Track | Key Outcome | Verified Evidence Class | Primary Report |
|---|---|---|---|
| **1. Real 2.5D Campaign Landscapes** | `RegionalEnvDiorama25D` rebuilt with opaque vertex-colored `52×34` relief terrain, rivers/bridges, winding stone roads, `MultiMeshInstance3D` vegetation (`~210` Medieval forest trees + Era II cypresses + Era I palms + Era V Art Deco towers/lamps), `MeshBatchHelper` static monument/GLB & ocean ship/island batching (`<= 2` active lights). Every regional map now runs at **151–186 draw calls** (`< 450` target, crushing `region_rim` from `731 -> 186` and `region_objavy` from `1,074 -> 166`). | Implemented, Automated Tested, Visually Inspected | [MAP_INTERACTION_REVIEW.md](MAP_INTERACTION_REVIEW.md) |
| **2. Direct Interactive Landmarks** | Generic circular pin buttons and rings removed (`ring.visible = false`, frameless button hitboxes). Landmarks themselves accept direct click (`activate_landmark`), expose restrained hover/selected/Boss world nameplates with overlap avoidance against `_info_panel`, and support keyboard/controller navigation (`ui_left/right/up/down`, `ui_accept`, `ui_cancel`). | Implemented, Automated Tested, Visually Inspected | [MAP_INTERACTION_REVIEW.md](MAP_INTERACTION_REVIEW.md) |
| **3. Shader-Free Comic Mode + Bright Candidates** | `ComicCutscenePlayer` now defaults to `shader_free_mode = true` (`0` active `ShaderMaterial`s vs `8–11` baseline) with non-shader Tween/clip/L1 rock & Reduced Motion compliance; `12` panels (8 darkest / all 7 `HIGH` severity + 5 era reps) audited with non-destructive source brightness candidates and `3`-column comparisons. **Recommendation: keep `shader_free_mode = true` default** while routing dark duplicate plates (`COMIC_ERA5_INTRO`, `COMIC_EPILOGUE_THRONE`, `COMIC_EPILOGUE_DEATH`) to the human artist. | Implemented, Automated Tested, Visually Inspected | [COMIC_SHADER_FREE_COMPARISON.md](COMIC_SHADER_FREE_COMPARISON.md) |
| **4. All 29-Character Asymmetry Audit** | Fixed `assets/characters/25d_multi/<cid>/` discovery bug so **29/29** rigs are quantitatively & visually audited (`8 exp_*` + `21` core). Revoked blind `Approved` on overly symmetrical/smooth core & expansion characters (`antika_hypatia`, `stredovek_enrico`, `rim_flavius`, `prohibicia_nitti`, `objavy_bartholomew`, `stredovek_jindrich`, `objavy_norrington`, `rim_cassius`, `exp_vaelen`, `exp_unnamed_scribe`, `exp_zdislava`, `exp_tommy_twohats`, etc.) and generated paint-over review guides without altering production PNGs. | Automated Audited, Visually Inspected | [CHARACTER_ASYMMETRY_AUDIT.md](CHARACTER_ASYMMETRY_AUDIT.md) |
| **5. Portable Toolchain, UX Metric & Clean Diff** | Removed hardcoded developer-machine paths; `D:\GameDevelopmentInfrastructure` / `LIALO_INFRA_DIR` made optional; documented free tools (`Krita`, `Blender`, `GIMP`, `Inkscape`); `setup_windows.ps1` honors `[VERIFY-ONLY MODE]` vs `-InstallPythonDeps`; `verify_toolchain.py --secret-scan --fresh-env` passes (`0` secrets). Unified UX metric baseline (**`15` eligible channels**, **`10/15 = 66.7%` visually transformed/replaced**, **`9/15 = 60.0%` prose-replaced**, `1/15` shortened-only excluded). Restored `graphify-out/` diff against `5b1be28` to **`0` files**. | Implemented, Automated Tested | [TOOLCHAIN_PORTABILITY_REPORT.md](TOOLCHAIN_PORTABILITY_REPORT.md) |
| **6. Final QA & Merge Gate Assessment** | Latest suites passing (`verify_campaign_overhaul`: **215/215**, `verify_v042_world_identity`: **134/134**), earlier post-`db65080` regressions (`v043` 97/97, `audio_mix` 26/26, `v041_mp` 22/22, `v0431` 49/49, `v050_phase5_motion` 175/175, `power_25d_p2b`, `feature_usage_audit`), OpenGL 3.3 `1366×768` + `1920×1080` captures inspected. Conditional **`GO FOR OWNER REVIEW`** — blocked from auto-merge into `main` pending owner playtest and human artist sign-off on flagged dark comics and high-symmetry characters. | Automated Tested, Visually Inspected | [FINAL_MERGE_READINESS.md](FINAL_MERGE_READINESS.md) |

---

## 2. Dual-Resolution OpenGL 3.3 Performance Summary (`NVIDIA GeForce RTX 4060`)

Measured via [`tools/capture_pre_merge_dual_res.gd`](../../tools/capture_pre_merge_dual_res.gd) into [`gpu_dual_res_metrics.json`](gpu_dual_res_metrics.json):

| Scene | Draw Calls (`1366×768`) | Draw Calls (`1920×1080`) | Target | Load (`1366` / `1920` ms) | VRAM (`1366` / `1920` MB) | Status |
|---|---:|---:|---:|---:|---:|---|
| `global_atlas` | `147` | `147` | `< 450` | `2,189` / `1,964` boot | `404.1` / `407.9` | **PASS** (`< 5s` boot) |
| `region_stredovek` | `186` | `186` | `< 450` | `624` / `1,956` | `436.8` / `451.8` | **PASS** (Visually Inspected) |
| `region_antika` | `185` | `185` | `< 450` | `333` / `275` | `437.0` / `452.1` | **PASS** (Visually Inspected) |
| `region_rim` | `186` | `186` | `< 450` | `299` / `455` | `437.2` / `452.2` | **PASS** (`-74.6%` vs `731` pre-batch) |
| `region_objavy` | `166` | `166` | `< 450` | `437` / `552` | `466.0` / `481.0` | **PASS** (`-84.5%` vs `1,074` pre-repair) |
| `region_prohibicia` | `151` | `151` | `< 450` | `405` / `293` | `466.2` / `481.1` | **PASS** (Visually Inspected) |
| `battle_live_ux` | `809` | — (`--maps-only` @ 1080p) | `< 900` | Live post-loader | `714.7` | **PASS** (`74.0 FPS` at capture) |
| `comic_shader_on_COMIC_ERA5_INTRO` | `44` (`11` shaders) | — | — | — | `248.7` | Baseline (dark crush) |
| `comic_shader_free_COMIC_ERA5_INTRO` | `43` (`0` shaders) | — | — | — | `248.7` | **PASS** (source plate needs redo) |
| `comic_shader_on_COMIC_ERA2_WIN` | `68` (`8` shaders) | — | — | — | `311.9` | Baseline (ink/warmth crush) |
| `comic_shader_free_COMIC_ERA2_WIN` | `50` (`0` shaders) | — | — | — | `311.9` | **PASS** (`+clarity`, `0` shaders) |
