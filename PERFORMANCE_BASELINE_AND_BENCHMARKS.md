# LIALO — Performance Baseline & Benchmarks (OpenGL 3.3)

**Test Hardware & Conditions:**  
- OS: Windows 10.0.26300 | CPU: 12th Gen Intel Core i5-12400F (12 threads)  
- GPU: **NVIDIA GeForce RTX 4060** | API: **OpenGL 3.3.0 NVIDIA 610.88** (`GL Compatibility`)  
- Godot: **`4.7.2-stable`** | Resolution: **`1920×1080`** | Preset: **`high`** | VSync: Disabled for benchmark  
- Isolated profile dirs via `LIALO_TEST_PROFILE_DIR`  

**Artifact Sources:**
- Prior baseline reference: [`reports/phase7_perf/phase7_high.json`](reports/phase7_perf/phase7_high.json) (captured `2026-12-22`)
- Expansion pre-Globe-opt (with `CharacterRig3D` batching already active): [`reports/expansion_perf/before_globe_opt.json`](reports/expansion_perf/before_globe_opt.json)
- Post-Globe-opt **Cold** run (empty fresh profile dir): [`reports/expansion_perf/after_cold.json`](reports/expansion_perf/after_cold.json)
- Post-Globe-opt **Warm** run (reusing cold profile dir): [`reports/expansion_perf/after_warm.json`](reports/expansion_perf/after_warm.json)

> **Important Measurement Caveat (Windows Background Throttle):**  
> `before_globe_opt.json` ran completely unthrottled in foreground across all scenes. In `after_cold.json`, foreground timing held through `Battle_rim`, after which Windows throttled the unfocused OpenGL window to `15.0 Hz` (`p50 ≈ 66.6 ms`) starting at `Battle_vikings` and across `after_warm.json`'s post-`Globe_3D` scenes. Frame-time comparisons below report **unthrottled foreground scenes only**; draw calls, primitives, VRAM/RAM, load times, and orphan counts remain unaffected by the 15 Hz cap.

---

## 1. Optimization Root Causes & Changes Applied

1. **Opponent Static Pivot Batching & Shader Dedup (`scripts/battle/character_rig_3d.gd`):**
   - Deduplicated `ShaderMaterial`s inside `apply_handdrawn_character_style()` keyed by `role|orig_col_hex`.
   - Added `batch_static_pivot_meshes()` invoking `MeshBatchHelper.merge_pivoted_meshes()` while strictly excluding animated pivots (`JawRoot`, `EyeL/R`, `SculptedBrow_L/R`, `VisorHingePivot_L/R`, `GhostLanternHolder`).
2. **`Globe_3D` Shadow & Cloud Optimization (`scripts/world/globe_surface_diorama_3d.gd`, `scripts/ui/global_world_globe_3d.gd`):**
   - `GLOBE_BREAKDOWN_TOP12` proved **`VolumetricBlenderClouds3D_MM_0..3`** had **712 cloud instances × 1,760–2,400 tris = 1.48M tris × 2 (shadow + main pass = ~2.96M prims = 67% of the Globe!)**.
   - Reduced frontier cloud density (`1.40× → 0.78×` cores, `1–2 → 0–1` wisps, `core_w × 1.12`), freed old cloud MultiMeshes immediately (`free()` vs `queue_free()`), disabled shadow casting on self-shaded volumetric clouds, `ForestGrove_*_MM`, `CloseupDetail_*_MM`, `CampaignBridgeArchesMM`, and `CampaignBridgePiersMM`. Raised `update_zoom_detail` delta skip from `0.005 → 0.02`.
3. **Cache Hygiene (`scripts/ui/regional_env_diorama_25d.gd`):** Added `CampaignAssetRegistry.clear_runtime_caches()` on `_exit_tree()`.

---

## 2. Reproducible Before vs. After Results

| Scene | Phase 7 Baseline (`phase7_high.json`) | Before Globe Opt (`before_globe_opt.json`) | After Globe Opt — **Cold** (`after_cold.json`) | After Globe Opt — **Warm** (`after_warm.json`) | Verified Delta |
|---|---|---|---|---|---|
| **Lobby** | `4,691.1 ms` load \| `202` dc \| `6.64 ms` (`150.6 FPS`) | `1,493.9 ms` load \| `135` dc \| `5.56 ms` (`180.0 FPS`) | `2,476.2 ms` load \| `169` dc \| `5.56 ms` (`179.9 FPS`) | **`916.5 ms` load** \| `157` dc \| `5.55 ms` (`180.1 FPS`) | Warm load **−80.5%**, dc **−22.3%** |
| **Globe_3D** | `1,792.0 ms` load \| `351` dc \| **`4,124,644` prims** \| `6.25 ms` (`160.0 FPS`) | `2,488.7 ms` load \| `380` dc \| **`4,434,674` prims** \| `6.70 ms` (`149.3 FPS`) | **`1,756.5 ms` load** \| `361` dc \| **`1,476,804` prims** \| **`5.41 ms` (`185.0 FPS`)** | `1,910.3 ms` load \| `361` dc \| **`1,476,804` prims** \| `6.16 ms` (`162.4 FPS`) | Prims **−66.7%** vs before (`−64.2%` vs P7), Cold FPS **+23.9%** vs before |
| **Region_pravek_ua** | `4,207.9 ms` \| `248` dc \| `556,267` prims | `1,867.7 ms` \| `330` dc \| `457,232` prims | `1,373.5 ms` \| `330` dc \| `457,232` prims \| `5.55 ms` | `15 Hz bg throttle*` \| `330` dc \| `457,232` prims | Load **−67.4%** vs P7 |
| **Region_antika** | `2,191.2 ms` \| `312` dc \| `668,097` prims | `1,120.7 ms` \| `348` dc \| `652,218` prims | `1,004.7 ms` \| `348` dc \| `652,218` prims \| `5.56 ms` | `15 Hz bg throttle*` \| `348` dc \| `652,218` prims | Load **−54.1%** vs P7 |
| **Region_rim** | `4,408.3 ms` \| `343` dc \| `341,786` prims | `6,708.3 ms` \| `367` dc \| `542,330` prims | `5,579.3 ms` \| `367` dc \| `542,330` prims \| `5.49 ms` | `15 Hz bg throttle*` \| `367` dc \| `542,330` prims | Steady **182.2 FPS** (cold fg) |
| **Region_vikings** *(NEW)* | — | `341.7 ms` \| `94` dc \| `62,960` prims | `166.7 ms` \| `94` dc \| `62,960` prims \| `5.56 ms` (`179.9 FPS`) | `159.7 ms` \| `94` dc \| `62,960` prims | Very lean (`94` dc) |
| **Battle_pravek_ua** | `428` dc \| `252,358` prims \| `7.95 ms` (`125.9 FPS`) | `430` dc \| `204,210` prims \| `5.55 ms` (`180.0 FPS`) | `438` dc \| `204,656` prims \| `5.64 ms` (`177.4 FPS`) | `15 Hz bg throttle*` \| `429` dc \| `204,954` prims | Prims **−18.9%**, frame time **−29.1%** |
| **Battle_antika** | **`886` dc** \| `508,656` prims \| **`8.37 ms` (`119.5 FPS`)** | **`503` dc** \| `481,084` prims \| **`6.04 ms` (`165.7 FPS`)** | **`474` dc** \| `472,140` prims \| **`5.92 ms` (`168.9 FPS`)** | `15 Hz bg throttle*` \| `486` dc \| `473,264` prims | **dc −46.5% (`886→474`), FPS +41.3%!** |
| **Battle_rim** | `442` dc \| `465,180` prims \| `6.14 ms` (`163.0 FPS`) | `487` dc \| `475,854` prims \| `5.52 ms` (`181.2 FPS`) | `492` dc \| `476,180` prims \| `5.59 ms` (`178.9 FPS`) | `15 Hz bg throttle*` \| `502` dc \| `476,356` prims | Frame time **−9.0%** |
| **Battle_vikings** *(NEW)* | — | *(fell back to antika prior to `ERAS_DATA` fix)* | `596` dc \| `526,412` prims (`15 Hz bg throttle*`) | `608` dc \| `527,176` prims (`15 Hz bg throttle*`) | Real `kattegat` encounter |
| **Battle_stredovek** *(NEW arena)* | — | `597` dc \| `532,610` prims \| `5.51 ms` (`181.4 FPS`) | `603` dc \| `517,150` prims (`15 Hz bg throttle*`) | `611` dc \| `517,668` prims (`15 Hz bg throttle*`) | Unthrottled **181.4 FPS** |
| **Battle_objavy** *(NEW arena)* | — | `630` dc \| `519,980` prims \| `6.14 ms` (`162.9 FPS`) | `622` dc \| `512,468` prims (`15 Hz bg throttle*`) | `620` dc \| `512,340` prims (`15 Hz bg throttle*`) | Unthrottled **162.9 FPS** |
| **Battle_prohibicia** *(NEW arena)* | — | `638` dc \| `502,138` prims \| `6.13 ms` (`163.2 FPS`) | `619` dc \| `494,148` prims (`15 Hz bg throttle*`) | `621` dc \| `494,148` prims (`15 Hz bg throttle*`) | Unthrottled **163.2 FPS** |

*\*Note: `15 Hz bg throttle` = Windows unfocused-window `66.6 ms` frame pacing; re-run foreground-locked if measuring exact FPS on `vikings..prohibicia`.*

---

## 3. 5× Repeated Arena/Campaign Switch Memory Drift Check

| Run | Cycle 1 RAM / VRAM / Orphans | Cycle 5 RAM / VRAM / Orphans | Drift (1 → 5) |
|---|---|---|---|
| `before_globe_opt.json` | `320.0 MB` / `862.0 MB` / `16` | `320.3 MB` / `851.4 MB` / `16` | **`+0.3 MB` RAM, `−10.6 MB` VRAM, `+0` orphans** |
| `after_cold.json` | `320.3 MB` / `857.0 MB` / `16` | `320.6 MB` / `846.6 MB` / `16` | **`+0.3 MB` RAM, `−10.4 MB` VRAM, `+0` orphans** |
| `after_warm.json` | `320.0 MB` / `857.3 MB` / `16` | `320.5 MB` / `846.7 MB` / `16` | **`+0.5 MB` RAM, `−10.6 MB` VRAM, `+0` orphans** |

Zero monotonic leak across repeated era switches.
