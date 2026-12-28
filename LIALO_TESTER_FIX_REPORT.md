# LIALO — External Playtester Bug Fix & Verification Report

**Branch:** `fix/tester-feedback-map-and-transition`  
**Base Commit:** `fd40c84536e38825c63a719eafc531d50881b66f` (`feat/playtest-polish-overhaul`)  
**Worktree:** `D:\downpour-godot-wt-playtest-telemetry`  
**Tester Source:** `D:\d tes.docx` (`0.5.0-demo-phase8` / `ca161e8`, Windows 11, RTX 3070 Laptop 8 GB, `2560×1440`), `D:\border.mp4`, `D:\prebliknutie.mp4`  
**Verification GPU:** NVIDIA GeForce RTX 4060 (OpenGL 3.3 Compatibility, `1366×768` & `1920×1080`)  
**Date:** 2026-12-28

---

## 1. Fix Status Summary

| ID | Area | Issue | Priority | Status |
|---|---|---|---|---|
| **BUG-01** | Prehistoric Ukraine | Wooden bridge & dirt road gap (right side) | P2 | `CONFIRMED FIXED` |
| **BUG-02** | Opening Comic → Globe | Main Menu brief flash during transition | P1 | `CONFIRMED FIXED` |
| **BUG-03** | Prehistoric Ukraine | Unclear white bone object & tree growing through house | P2 | `CONFIRMED FIXED` |
| **BUG-04** | Ancient Egypt | Camera enters outer sandstone border cliffs | P1 | `CONFIRMED FIXED` |
| **BUG-05** | Imperial Rome | Grass poking through / gaps in Via Appia basalt road | P2 | `CONFIRMED FIXED` |
| **BUG-06** | Imperial Rome | Colosseum & Roman building road clearance / grounding | P2 | `CONFIRMED FIXED` |

---

## 2. Root Causes & Implemented Fixes

### BUG-01 — Prehistoric Ukraine Wooden Bridge & Road Gap
- **Root Cause:** `prv_river_timber_bridge.glb` scaled at `0.86` ends its outer planks at `±2.16 m`, while `_build_smooth_catmull_roads()` suppressed road quads for `along_br < 2.04 m`, leaving discrete spline segments exposed near the outer plank edges.
- **Fix (`scripts/ui/regional_env_diorama_25d.gd`):** Tightened road suppression to `along_br < 1.80 m` (so dirt tucks `~0.36 m` under outer planks on **both** left & right sides), adjusted approach ramp to `_pravek_bridge_deck_y - 0.012` over `1.85..4.50 m`, and widened embankment grading (`1.65..8.8 m` → `deck_y - 0.035`).
- **Evidence:** `verify_tester_feedback_fixes.gd`: left gap = `-0.159 m`, right gap = `-0.234 m` (solid overlap). Visual: `before_01_prv_bridge.png` → `after_01_prv_bridge.png`.

### BUG-02 — Opening Comic → World Globe Main Menu Flash
- **Root Cause (verified in `prebliknutie.mp4` @ `00:05.000`):** `COMIC_GLOBAL_OPENING` ran over visible `menu_control`. When `ComicCutscenePlayer.stop_scene()` hid itself before emitting `scene_finished`, `_enter_campaign_world_map()` ran `_play_transition_to()` starting `transition_curtain.color.a = 0.0` (exposing `MAIN_MENU` underneath for a brief frame/fade).
- **Fix (`scripts/downpour_root.gd`):**
  - Hidden & disabled `menu_control` synchronously when `COMIC_GLOBAL_OPENING` starts and again inside the `scene_finished` handler before `_enter_campaign_world_map(true)`.
  - Added `from_comic: bool = false` path switching directly to `ScreenState.WORLD_3D` with a dark **fade-in** curtain (`alpha 0.92 → 0.0`, `0.24 s`), never fading up from `0.0` over `MAIN_MENU`.
- **Evidence:** `verify_tester_feedback_fixes.gd` verified `menu_control.visible == false` on every frame across the transition and landing directly on `ScreenState.WORLD_3D (2)`.

### BUG-03 — Prehistoric Ukraine Unclear White Object & Tree-in-House
- **Root Cause:**
  1. `CampaignBiomePopulator.populate_era_ecosystem()` executed `UNIQUE BUILDINGS` **after** Trees/Rocks/Vegetation, causing trees to spawn straight inside huts (reproduced in `before_02_prv_objects.png`).
  2. `prv_bone_totem_shelter.glb` has bright untextured bone accents (`accent_bone`), reading as a stark white visual glitch; the distant woolly mammoth path (`z = -18.5`) also clipped close to the steep northern waterfall gorge edge.
- **Fix (`scripts/world/campaign_biome_populator.gd`, `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/campaign_ambient_wildlife.gd`):**
  - Placed curated `UniqueBldg_Curated_ShamanDomeLodge` and all `UNIQUE BUILDINGS` **FIRST**; recorded every footprint in `bldg_clearances`; rejected trees within `radius + 1.95 m`, rocks within `radius + 0.85 m`, and vegetation within `radius + 0.75 m`; passed `road_polylines` so buildings also stay `≥ 2.35 m` off the road.
  - Applied warm aged-ivory bone tint (`Color(0.56, 0.48, 0.36)`, roughness `0.88`) and `no_batch=true` to `prv_bone_totem_shelter` so `MeshBatchHelper` preserves the tinted material.
  - Adjusted distant mammoth path to `Vector2(-12.0, -16.5) → Vector2(36.0, -16.5)` on the flat steppe east of the gorge.
- **Evidence:** `verify_tester_feedback_fixes.gd`: `12` unique buildings tracked, `hits=0` tree trunks inside buildings, `bone_totem_shelter` tinted (`found=true tinted=true`). Visual: `before_02_prv_objects.png` → `after_02_prv_objects.png` / `after_02b_prv_village_overview.png`.

### BUG-04 — Ancient Egypt Camera Entering Outer Border Cliffs
- **Root Cause (verified in `border.mp4` & reproduced in `before_03_egypt_south_border.png`):** Symmetric `get_pan_bounds` allowed `pan_z` up to `+75.9`. Because the oblique Egypt camera sits `39–144 m` south of `look_pt`, panning south pushed `_cam.position.z` to `+115..+207` — directly inside the southern cliff massif (`z = 98..162`).
- **Fix (`scripts/world/egypt_campaign_world_builder.gd`, `scripts/ui/regional_env_diorama_25d.gd`):**
  - Pushed South horizon cliff rows safely south (`sz_inner = 148..172`, `sz_outer = 186..218`).
  - Replaced symmetric `antika` `get_pan_bounds` with asymmetric oblique-safe bounds (`max_x ∈ [92, 110]`, `min_z_north = -52`, `max_z_south = clampf(130.0 - cam_z_off, 24.0, 48.0)`).
  - Added hard pan clamp before `_apply_camera_transform()` plus hard camera containment (`x ∈ [-134, 134]`, `z ∈ [-84, 132]`, `y >= sample_height + 9.0`).
- **Evidence:** `verify_tester_feedback_fixes.gd`: `clips=0` across all 4 borders & zooms (`0.14, 0.22, 0.35, 0.52`), `unreachable=0` across all 10 encounter pins. Visual: `before_03_egypt_south_border.png` → `after_03_egypt_south_border.png`, `after_04_egypt_south_unzoom.png`, `after_10_egypt_sw_1080p.png` (`1920×1080`).

### BUG-05 — Imperial Rome Missing Basalt Road Segments
- **Root Cause:** `86` Via Appia samples sat below the linearly interpolated terrain triangles (`GRID_COLS=216 × GRID_ROWS=152` over `360×240`), with max terrain penetration `0.63 m` at `(41.99, -32.03)` north of `rome_castrum_fort` (`before_05_rome_castrum_road.png`).
- **Fix (`scripts/world/rome_campaign_world_builder.gd`):**
  - Added exact barycentric mesh-triangle height helper `_sample_terrain_tri_y` + `_road_surface_clearance_y` matching `_build_terrain_mesh` vertex-for-vertex.
  - Raised road centerline (`+0.14 m`), curbs (`+0.105 m`), and circular encounter aprons (`+0.145 / +0.105 m`) above rendered terrain triangles; darkened outer skirt vertex colors (`Color(0.46, 0.44, 0.40)`) with `skirt_drop = 0.42` so hillside curves blend cleanly instead of flashing white.
- **Evidence:** `verify_tester_feedback_fixes.gd`: `count=0 max=0.000` Via Appia terrain penetrations. Visual: `before_05_rome_castrum_road.png` → `after_06_rome_castrum_road.png`.

### BUG-06 — Imperial Rome Colosseum, All 9 Landmarks & Wildlife
- **Root Cause:** In `fd40c84`, `rome_colosseum_arena` was already clear of Via Appia (`6.95 m`), but `rome_castrum_fort` (`3.10 m`) and `rome_insulae_market` (`3.63 m`) encroached closely on the road; additionally, `prv_steppe_hawk.glb` and `prv_woodland_bird.glb` lacked `.import` files, causing all 3 eras to fall back to primitive white/brown box birds (`image7.png`).
- **Fix (`scripts/world/rome_campaign_world_builder.gd`, `scripts/world/campaign_ambient_wildlife.gd`):**
  - Relocated `rome_castrum_fort` south (`20.6 * GEO_SCALE, -9.2 * GEO_SCALE` → **`6.98 m`** clear) and `rome_insulae_market` west (`-29.2 * GEO_SCALE, 4.2 * GEO_SCALE` → **`7.40 m`** clear); nudged `rome_colosseum_arena` slightly north (`-8.2 * GEO_SCALE, 8.2 * GEO_SCALE` → **`7.71 m`** clear) and added explicit `half_ext` corner sampling on all 9 Roman landmarks.
  - Added cached `GLTFDocument` runtime loader fallback in `CampaignAmbientWildlife._load_bird_scene()` and upgraded `"antika"` & `"rim"` birds to real sculpted GLB birds (`box=0`).
- **Evidence:** All 9 Roman landmarks clear (`6.65–15.78 m`), `box=0` primitive birds. Visual: `after_06_rome_castrum_road.png`, `after_07_rome_colosseum.png`, `after_08_rome_aqueduct.png`, `after_09_rome_ostia_insulae_pantheon.png`.

---

## 3. Changed & Created Files (11 Files)

**Modified scripts (6):**
- `scripts/downpour_root.gd`
- `scripts/ui/regional_env_diorama_25d.gd`
- `scripts/world/campaign_ambient_wildlife.gd`
- `scripts/world/campaign_biome_populator.gd`
- `scripts/world/egypt_campaign_world_builder.gd`
- `scripts/world/rome_campaign_world_builder.gd`

**New verifier (1):**
- `tools/verify_tester_feedback_fixes.gd`

**New deliverable reports (4):**
- `LIALO_TESTER_FEEDBACK_CS.md`
- `LIALO_TESTER_FIX_REPORT.md`
- `LIALO_UNVERIFIED_TESTING_GUIDE.md`
- `LIALO_MAP_INTEGRITY_REPORT.md`

---

## 4. Automated Test & Regression Results

| Suite | Result | Exit Code |
|---|---|---:|
| `tools/verify_tester_feedback_fixes.gd` | **15 passed, 0 failed** | `0` |
| `tools/verify_campaign_progression_e2e.gd` | **30 passed, 0 failed** | `0` |
| `tools/verify_pre_playtest_gameplay.gd` | **39 passed, 0 failed** | `0` |
| `tools/verify_campaign_encounters.gd` | **695 passed, 0 failed** | `0` |
| `tools/verify_global_opening_cinema.gd` | **121 passed, 0 failed** (P1/P6/P7/P8 SHA-256 unchanged, P2–P5 redesigned, P8 24-frame wind loop intact) | `0` |
| `python tools/verify_i18n.py --require-all-10` | **0 errors**, 100% parity & glyph coverage (`3,849` EN keys) | `0` |
| `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | **0 leaked credentials** | `0` |
| `--check-only` (all 6 modified scripts) | **PASS** | `0` |
| `tools/verify_egypt_rome_campaigns.gd` *(pre-existing)* | `218 passed, 13 failed` — legacy renamed `res://assets/models/env_kits/env_*.glb` paths (see note below) | `1` |

> **Pre-existing failure noted honestly:** `tools/verify_egypt_rome_campaigns.gd` checks obsolete flat paths under `res://assets/models/env_kits/env_*.glb` that were replaced in an earlier phase by `env_kits/egypt/*` and `env_kits/rome/*`. Not modified here to stay strictly within task scope.

---

## 5. Remaining Limitations & Human Checks

- Human re-test on the tester's original `2560×1440` RTX 3070 Laptop setup is still recommended (automated GPU verification ran at `1366×768` and `1920×1080` on RTX 4060).
- All unchecked items from `d tes.docx` remain unverified by a human and are listed in `LIALO_UNVERIFIED_TESTING_GUIDE.md`.
- Note: `after_06_rome_castrum_road.png` shows the continuous Via Appia road running across a gentle hillside embankment with darkened stone side skirts; future artistic polish can widen the terrain pad smoothly along the Rubicon curve if desired.
