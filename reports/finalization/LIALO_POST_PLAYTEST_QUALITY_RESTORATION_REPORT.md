# LIALO — Post-Playtest Quality Restoration, Campaign Rebuild & HUD Redesign Report

- **Branch:** `feat/post-merge-milestone-v051` (base `28b046e`, commits `623ab07`, `a8849a7`, `ce8da03`, + final QA/report commit; `main` untouched, zero PR merges, zero release tags)
- **Engine / Render Target:** Godot `4.7.2.stable` — OpenGL 3.3 (`GL Compatibility`) on NVIDIA GeForce RTX 4060
- **Owner Approval Status:** **NOT HUMAN APPROVED YET** — requires interactive owner playtesting on the updated `feat/post-merge-milestone-v051` build.

---

## 1. Status & Evidence Summary

| Domain | Status | Evidence Tier |
|---|---|---|
| **Priority 0: Battle HUD Overload Redesign** | Completed | Implemented + Headless Tested + Live OpenGL 3.3 Visually Inspected (`1366×768`, `1920×1080`) |
| **Priority 1: Blender 3D Campaign Env Kits (25 `.glb`s)** | Completed | Sculpted in Blender 5.3 + Headless `GLTFDocument` Verified + Visually Inspected In-Game |
| **Priority 1: All 5 Regional Maps Rebuilt as 3D Worlds** | Completed | Implemented (`antika`, `rim`, `stredovek`, `objavy`, `prohibicia`) + Headless Tested + Live OpenGL 3.3 Visually Inspected (`1366×768`, `1920×1080`) |
| **Priority 2: Weird Blue Background Lines & Dark Lighting Regression** | Completed | Root-Caused (`SPEC_STORM` shader prewarm) + Fixed + Live OpenGL 3.3 Visually Inspected |
| **Priority 3/4: Multi-Frame Perf & Dual-Res QA** | Completed | Measured live at `1920×1080` (`perf_profile_v052.json`) + `1366×768` & `1920×1080` captures |
| **Regression Suites (`CORE`, `EXT1`, `EXT2`, `i18n`, Secret Scan)** | Passed | Executed cleanly after final code edits |
| **Human Playtest Approval** | Pending Owner Review | Not claimed — awaiting owner interactive playtest |

---

## 2. Priority 0 — Battle HUD Overload Root Causes & Redesign

### Root Causes Diagnosed (`before_1366x768_battle_hud.jpg`)
1. **Top-left:** Permanent verbose `_win_cond_sub_lbl` subtitle sat under `SCORE: 0 / 220 (0%)`, while `ScoreBoardBg3D` rendered a permanent 168px-tall dark walnut rectangle holding an idle `0 × 1 = +0` equation panel (`combo_hud_grp`) and turn-history list (`Turns: ...`) even when no cards were staged.
2. **Top-center:** `_encounter_rule_pill` (`[NILE_F] SCORE`) stacked vertically underneath `_table_state_token_pill`, crowding the upper third over the opponent silhouette.
3. **Top-right:** Redundant permanent `boss_rule_lbl` multi-line text box duplicated `_boss_intent_pill` below the Rival Heartbeat HP display.
4. **Bottom-left, Bottom-right & Overlays:** Non-urgent `turn_timer_pill` floated over `YOUR TURN` when calm (`> 15s`), `_shortcut_hint_pill` (`[W] Play • [E] Combo...`) sat permanently in the bottom-right, and first-encounter hints (`_check_campaign_micro_tutorial`, `_try_show_unlock_tip`) automatically popped blocking panels (`TABLETOP RELICS`, `THEODORIC'S COUNSEL`) over cards mid-match.

### Information Hierarchy Redesign ([`scripts/battle_table_3d.gd`](file:///D:/downpour-godot/scripts/battle_table_3d.gd), commit `623ab07`)
- **Primary:** Retained only immediate tactical readouts cleanly separated from cards: Chalice + compact `ScoreHeaderBg` + bare `player_hp_heart` top-left, single sleek suit/state badge (`_table_state_token_pill`) top-center, `rival_hud_grp` + bare `rival_hp_heart` top-right, and `YOUR TURN` (`turn_banner_grp`) + `bottom_left_status_pill` bottom-left.
- **On-Demand / Context-Sensitive:**
  - Replaced `ScoreBoardBg3D` lower rectangle with circular `ChaliceMedallionBg` + compact `ScoreHeaderBg`; `combo_hud_grp` + `score_calc_bg_anim_rect` stay hidden when idle and animate in dynamically on card staging, scoring slams, or Tutorial Lesson 3+ (while preserving `SCORE_LEDGER_RECT (165, 52, 296, 96)`).
  - Permanently hid redundant `boss_rule_lbl`, `_win_cond_sub_lbl`, `score_history_lbl`, and stacked `_encounter_rule_pill`; folded objective & rule descriptions into tooltips on `player_hud_grp` and `_table_state_token_pill`.
  - Converted `_boss_intent_pill` into a compact single-line threat seal (`-362..-144, y=92..122`) left of Rival Heart, shown only on Elite/Boss/mod encounters with full counterplay in its tooltip.
  - Hidden `_shortcut_hint_pill` by default (`[H]` keybind still toggles it), restricted `turn_timer_pill` visibility to `<= 15.0s` urgency, and routed spontaneous `_check_campaign_micro_tutorial` & `_try_show_unlock_tip` alerts cleanly into `combat_log_drawer`.

---

## 3. Priority 2 — Background Lines & Corrupted Lighting Regression Fix

### Root Cause
In `BattleTable3D._prewarm_battle_shaders_and_fx()` (`_prewarm_power_vfx_for_pids(["SPEC_STORM"])`), prewarming attached `tavern_reality_shift` to `card_vfx` and drove `card_vfx._apply_animation_state(1.62)` (Storm climax). That switched `tavern_wall_shift.gdshader` to `shift_mode = 2` (`shift_amount = 1.0`, rendering glowing blue/slate lightning fissures behind the battle table) and darkened `gfx_env` & hearth lights *before* `EraEnvironmentDirector.apply_era_atmosphere()` snapshotted `gfx_env` as the baseline (and tutorial matches never called `EraEnvironmentDirector` at all).

### Fix ([`scripts/battle/tavern_reality_shift.gd`](file:///D:/downpour-godot/scripts/battle/tavern_reality_shift.gd) & [`scripts/battle_table_3d.gd`](file:///D:/downpour-godot/scripts/battle_table_3d.gd), commit `623ab07`)
- Added `_shift_active` state tracking and auto-reset guard inside `TavernRealityShiftController.register_environment()`, plus explicit `shift_mode = 0` cleanup when clearing shifts.
- Deferred attaching `card_vfx.set_reality_shift_controller(tavern_reality_shift)` until *after* the `0.08s` sub-pixel shader prewarm compiles, and added explicit `tavern_reality_shift.reset()` before `EraEnvironmentDirector.apply_era_atmosphere()` and inside the `tutorial_mode` reset path.
- **Visual Verification:** Live OpenGL 3.3 captures at `1366×768` and `1920×1080` confirm warm candlelit stone walls with zero blue Storm lines or fissures.

---

## 4. Priority 1 — Campaign Visual Baseline Restoration & 3D World Rebuild

### Baseline Reference & Root Causes Replaced
- **Historical Visual Reference Identified:** Commit `7392ce8` (*v0.5.0: detailed 3D pirate ships/islands, unified campaign HUD*) and reference shots [`docs/media/03_world_map_3d.jpg`](file:///D:/downpour-godot/docs/media/03_world_map_3d.jpg), [`docs/media/05_battle_table.jpg`](file:///D:/downpour-godot/docs/media/05_battle_table.jpg).
- **Root Causes in Prior `v0.5.1` Maps:**
  1. `RegionalEnvDiorama25D` stretched 2D painted `terrain_*.png` charts onto 3D heightfields while spawning hundreds of single raw `_cone_mesh` triangular trees/rocks and primitive `_box_mesh` cottages.
  2. `PirateOceanMap3D` set `ALPHA = mix(0.46, 0.68, ...)` in `pirate_ocean_water.gdshader`, leaking the flat `terrain_objavy.png` image plane underneath the 3D waves.

### Deliverables Implemented
1. **25 Sculpted Blender 5.3 `.glb` Historical Environment Kits** ([`tools/blender_build_campaign_env_kits.py`](file:///D:/downpour-godot/tools/blender_build_campaign_env_kits.py) -> `assets/models/env_kits/`, commit `a8849a7`):
   - **Foliage & Landforms (6):** `env_palm_tree.glb`, `env_cypress_tree.glb`, `env_bohemia_pine.glb`, `env_bohemia_oak.glb`, `env_sandstone_mesa.glb`, `env_alpine_crag.glb` (curved trunks, radiating fronds, multi-lobe organic crowns, zero bare cones).
   - **Egypt (`antika`):** `env_egypt_pyramid.glb`, `env_egypt_temple.glb`, `env_egypt_lighthouse.glb`, `env_egypt_village.glb`.
   - **Imperial Rome (`rim`):** `env_rome_aqueduct.glb`, `env_rome_colosseum.glb`, `env_rome_temple.glb`, `env_rome_villa.glb`.
   - **Medieval Europe (`stredovek`):** `env_medieval_castle.glb`, `env_medieval_village.glb`, `env_medieval_bridge.glb`, `env_medieval_mine.glb`.
   - **Age of Piracy (`objavy`):** `env_pirate_island.glb`, `env_pirate_fort.glb`, `env_pirate_harbor.glb`.
   - **1920s Prohibition (`prohibicia`):** `env_chicago_tower.glb`, `env_chicago_warehouse.glb`, `env_chicago_speakeasy.glb`, `env_chicago_rail_bridge.glb`.
2. **Triplanar Terrain & Opaque Ocean Shaders** (commit `ce8da03`):
   - [`shaders/campaign_terrain_3d.gdshader`](file:///D:/downpour-godot/shaders/campaign_terrain_3d.gdshader): World-space triplanar biome height/slope shader using tileable project textures (`map_ground.png`, `outer_grass.png`, `mountain_rock.png`) + woodcut contour ink accents. Zero stretched 2D map textures.
   - [`shaders/pirate_ocean_water.gdshader`](file:///D:/downpour-godot/shaders/pirate_ocean_water.gdshader): Restored opaque multi-octave sunlit Caribbean turquoise water with animated swells and seafoam crests.
3. **True 3D Navigable Environments across All 5 Eras** ([`scripts/ui/regional_env_diorama_25d.gd`](file:///D:/downpour-godot/scripts/ui/regional_env_diorama_25d.gd), [`scripts/ui/pirate_ocean_map_3d.gd`](file:///D:/downpour-godot/scripts/ui/pirate_ocean_map_3d.gd), [`scripts/ui/regional_map_25d.gd`](file:///D:/downpour-godot/scripts/ui/regional_map_25d.gd)):
   - `114×78` terrain meshes (`160×160` extended sea in Piracy), era-tailored `ProceduralSkyMaterial` golden-hour/noir skies, atmospheric distance fog, shadow-casting sunlight, distant horizon mesas/crags/skyscrapers/archipelago islands, Catmull-Rom roads with arched stone/steel bridges, animated water bands, Blender architectural kits skinned with woodcut textures, plus streamlined compact encounter badges (`✓ 1`..`♛ 10`) revealing full city banners cleanly on hover/selection.
   - Preserved original `assets/maps/terrain_*.png`, `assets/models/map/landmark_*.glb`, all 50 encounters, rewards, progression, keyboard/mouse pan-zoom exploration, and save compatibility.

---

## 5. Before / After Screenshot Gallery (`1366×768` & `1920×1080`)

| View | Artifact Path |
|---|---|
| **Before: Active Battle HUD & Blue Wall Regression (`1366×768`)** | [`before_1366x768_battle_hud.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/before_1366x768_battle_hud.jpg) |
| **After: Active Battle HUD (`1366×768` / `1920×1080`)** | [`1366x768_08_battle_active_hud.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_08_battle_active_hud.jpg) / [`1920x1080_08_battle_active_hud.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_08_battle_active_hud.jpg) |
| **After: Guided Tutorial Table (`1366×768` / `1920×1080`)** | [`1366x768_10_battle_tutorial.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_10_battle_tutorial.jpg) / [`1920x1080_10_battle_tutorial.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_10_battle_tutorial.jpg) |
| **Global Papyrus Chronicle Atlas (`1366×768` / `1920×1080`)** | [`1366x768_02_global_atlas.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_02_global_atlas.jpg) / [`1920x1080_02_global_atlas.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_02_global_atlas.jpg) |
| **Era 1: Ancient Egypt & Nile 3D (`1366×768` / `1920×1080`)** | [`1366x768_03_env_antika.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_03_env_antika.jpg) / [`1920x1080_03_env_antika.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_03_env_antika.jpg) |
| **Era 2: Imperial Rome 3D (`1366×768` / `1920×1080`)** | [`1366x768_04_env_rim.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_04_env_rim.jpg) / [`1920x1080_04_env_rim.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_04_env_rim.jpg) |
| **Era 3: Medieval Europe 3D (`1366×768` / `1920×1080`)** | [`1366x768_05_env_stredovek.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_05_env_stredovek.jpg) / [`1920x1080_05_env_stredovek.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_05_env_stredovek.jpg) |
| **Era 4: Age of Piracy & Caribbean 3D (`1366×768` / `1920×1080`)** | [`1366x768_06_env_objavy.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_06_env_objavy.jpg) / [`1920x1080_06_env_objavy.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_06_env_objavy.jpg) |
| **Era 5: 1920s Prohibition America 3D (`1366×768` / `1920×1080`)** | [`1366x768_07_env_prohibicia.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_07_env_prohibicia.jpg) / [`1920x1080_07_env_prohibicia.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_07_env_prohibicia.jpg) |
| **Deck Builder & Peddler Shop (`1366×768` / `1920×1080`)** | [`1366x768_11_deck_builder.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1366x768_11_deck_builder.jpg) / [`1920x1080_12_peddler_shop.jpg`](file:///D:/downpour-godot/docs/art_review/assets/v052_restoration/1920x1080_12_peddler_shop.jpg) |

---

## 6. Performance Profile (`1920×1080` OpenGL 3.3, RTX 4060)

Measured via [`tools/profile_v052_performance.gd`](file:///D:/downpour-godot/tools/profile_v052_performance.gd) over 35 steady frames per scene ([`perf_profile_v052.json`](file:///D:/downpour-godot/reports/finalization/perf_profile_v052.json)):

| Scene | Median (`p50`) | `p95` Frame Time | Avg Transition Load | Draw Calls | VRAM |
|---|---:|---:|---:|---:|---:|
| `MainMenu` | 5.56 ms | 5.65 ms | 33.7 ms | 54 | 343.9 MB |
| `OptionsModal` | 5.55 ms | 6.57 ms | 198.0 ms | 1,471 | 383.0 MB |
| `GlobalAtlas` | 5.56 ms | 5.71 ms | 355.0 ms | 246 | 446.5 MB |
| `Region_antika` | 5.56 ms | 5.67 ms | 317.7 ms | 390 | 516.9 MB |
| `Region_rim` | 5.55 ms | 5.66 ms | 216.9 ms | 472 | 533.1 MB |
| `Region_stredovek` | 5.54 ms | 5.66 ms | 233.7 ms | 352 | 551.8 MB |
| `Region_objavy` | 5.57 ms | 5.66 ms | 122.4 ms | 198 | 554.8 MB |
| `Region_prohibicia` | 5.56 ms | 5.63 ms | 166.9 ms | 287 | 569.8 MB |
| `BattleActive` | 5.97 ms | 7.29 ms | 857.2 ms | 791 | 848.2 MB |
| `TutorialColdEntry` | 5.53 ms | 5.96 ms | 73.6 ms | 772 | 838.5 MB |

---

## 7. Automated Verification Results (Post-Final-Edit)

All headless suites ran with isolated `LIALO_TEST_PROFILE_DIR` directories:
- `run_all_verifiers_headless.gd` (`CORE` mode): **6/6 PASS** (`ci-smoke`, `tex-cache-regression`, `wav-isolation-regression`, `audit-closure`, `audio-mix`, `progression-mp`).
- `verify_visual_renaissance_v051.gd`: **87/87 PASS**.
- `verify_player_journey_ux.gd`: **33/33 PASS**.
- `verify_engine_30.gd`: **28/28 PASS**.
- `verify_gameplay_overhaul.gd`: **7/7 groups PASS**.
- `verify_hud_and_controls.gd`: **27/27 PASS**.
- `verify_v0431_tutorial_recovery.gd`: **49/49 PASS**.
- `verify_v041_campaign_integrity.gd`: **41/41 PASS**.
- `verify_campaign_encounters.gd`: **695/695 PASS** (all 50 encounters).
- `verify_campaign_expansion.gd`: **98/98 PASS**.
- `verify_v041_mp_integrity.gd`: **22/22 PASS**.
- `verify_v043_player_experience.gd`: **97/97 PASS**.
- `verify_save_migration.gd`: **12/12 PASS**.
- `python tools/verify_i18n.py`: **PASS** (`0` errors, all 10 locales × 3,250 EN keys, 100% glyph coverage).
- `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`: **PASS** (`0` leaked credentials).

---

## 8. Remaining Limitations & Items Awaiting Owner Review

1. **Automated Capture Caveat (`01_lobby_menu`):** `capture_post_playtest_qa.gd` captured `01_lobby_menu.jpg` before `_play_menu_entrance` finished sweeping in main menu buttons, showing flying lobby cards + `OPTIONS`/`QUIT` only. Actual interactive Lobby transitions cleanly after ~2.8s.
2. **Pre-existing Peddler Shop Detail Overlay:** In `1920x1080_12_peddler_shop.jpg`, the top hover inspection banner overlaps the top shop header row when hovering the first item (pre-existing layout untouched by this milestone).
3. **Human Visual & Playtest Sign-Off Required:** Live interactive camera exploration feel (mouse pan/zoom damping across all 5 rebuilt 3D maps), subjective artistic judgment of the 25 Blender kits and terrain lighting, and real match flow with the decluttered Battle HUD await owner playtest approval.
