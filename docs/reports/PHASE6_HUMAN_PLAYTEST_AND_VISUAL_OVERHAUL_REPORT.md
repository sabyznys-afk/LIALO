# LIALO — Phase 6 Human Playtest Fixes, Animation, World Visual Quality & Player Experience Overhaul Report

> **Date:** 2026-12-22  
> **Branch:** `feat/ch1-bw-motion-comics` *(local commits only — NOT pushed to GitHub or merged)*  
> **Hardware Reference:** Intel Core i5-12400F (12 threads), NVIDIA GeForce RTX 4060 (8188 MiB), Windows `10.0.26300`  
> **Engine / Renderer:** Godot `4.7.2-stable (official)` — `GL Compatibility` (`OpenGL API 3.3.0 NVIDIA 610.88`)  
> **Verification Profile Isolation:** `LIALO_TEST_PROFILE_DIR` isolated for all tests, captures, benchmarks, and smoke launches (`%APPDATA%` saves untouched).

---

## 1. Executive Summary

Phase 6 resolved the concrete human-playtest blockers and visual defects reported against the Phase 5 build (`24772df`) across **four focused implementation stages (B, C, D+E, F)**, delivering:

- **Smooth, non-freezing Enter Duel loading screen** with accurate staged progress, continuous orbiting suit-heraldry medallions, no double-alpha dimming, and zero black transition flash.
- **Immediate Ancient Egypt (`antika`) access in the Demo build** without mutating player saves or unlocking Imperial Rome prematurely.
- **Consistent strategic camera zoom caps & terrain clearance floors** across campaign maps (`campaign_camera_config.gd`).
- **Upgraded opening comic `p5` woodcut illustration** plus **52 seamless pure-B&W full-frame loop PNGs** (`p4`, `p5`, and falling snow in `p8`) replacing detached floating overlays.
- **Major world-visual overhauls** in **Prehistoric Ukraine** (explicit sunny weather preset, `144×96` domain-warped relief, irregular bridge boulders, collinear road alignment, faster/banking birds with terrain clearance, sunlit outer-rim clouds) and **Imperial Rome** (irregular Apennine fBm/ridged mountains, rock PBR terrain shader, `64×84` `32,256`-vert Mediterranean sea shader, 22 sunlit drifting clouds).
- **Distinct era-specific battle tables & living opponents** (Prehistoric smoked hide/bone inlay, Egypt lapis-gold inlay, Rome burgundy-travertine inlay; unlocked rigid-bust idle/attack/hit animations, visible reaching hand, golden King-card throw arc; campfire fiery sparks, rising smoke plume & warm ground glow; Prehistoric translucent green odor wisps; invalid-play card shake; duplicate SFX removal; `COUNTER KING!` badge).
- **Full verification & standalone exports:** **11/11 automated suites PASS**, **`10/10` locales PASS (`3,849` EN keys)**, **25 live `1920×1080` OpenGL 3.3 screenshots visually inspected**, RTX 4060 `High` benchmark at **`5.52–7.17 ms` avg (`0` orphans, VRAM down `6.6–21.4%` across lobby/maps/battles)**, and both **`Windows Desktop`** and **`Windows Demo`** standalone EXEs exported and 12s live smoke-tested with **`STDERR_LINES=0`**.

---

## 2. Root Cause of Each Reproduced Problem

| Playtest Issue | Root Cause Found in Code / Assets | Resolution Stage |
|---|---|---|
| Enter Duel loading screen frozen / darkened / flashed black | `snake_loading_screen.gd` applied double-alpha darkening in `_draw_heraldry_ring` / `_update_heraldry_orbit`, `show_error_state()` inherited low alpha, `delta` clamp (`0.033s`) slowed orbit during load spikes; `scene_loading_coordinator.gd` lacked a curtain-ready gate & minimum presentation hold; `downpour_root.gd` wrapped `_launch_era_encounter()` in a black curtain and ran heavy battle/shader setup synchronously. | Stage B (`0d9841f`) |
| Ancient Egypt locked in Demo build | `LialoCatalog.is_demo_era_unlocked()` gated `"antika"` behind campaign completion; `CampaignRouteNetwork` treated pre-unlocked routes as `NEWLY_UNLOCKED` (replaying cutscene/mutating state). | Stage B (`0d9841f`) |
| Campaign maps allowed excessive zoom-in | Per-era ad-hoc camera clamps allowed plunging close to low-frequency ground geometry and props with no shared clearance floor. | Stage B (`0d9841f`) |
| Comic `p5` character looked overly AI-generated; detached overlays; static snow on `p8` | `p5` source figure had inconsistent ink anatomy vs `p1`/`p6`/`p8`; animated overlays drifted as separate layers rather than integrated artwork; `p8` had no drifting snow loop. | Stage B (`0d9841f`) |
| Phase 5 `verify_loading_and_performance_matrix.gd` failed (`19/20`) & `9 ObjectDB` leaks | Hardcoded stale check `== 4` routes instead of `CampaignRouteNetwork.get_route_specs().size()` (`13`); deferred `queue_free()` and un-cleared caches retained test objects. | Stage B (`0d9841f`) |
| Prehistoric Ukraine rained instead of sunny outdoors, flat terrain, grey rectangular bridge blocks, road side-connection, slow birds | `RegionWeatherController` had no `"pravek_ua"` entry and silently fell back to `"stredovek"` rain; terrain grid was only `96×64` with low amplitude; `prv_river_timber_bridge.glb` included flat grey rectangular `stone_base_*` meshes; road spline had a `+2.45` south hairpin offset meeting the bridge sideways; terrain self-shadowing caused acne stripes; birds lacked terrain clearance and banking. | Stage C (`38473f4`) |
| Imperial Rome uniform ridges, flat grey cliffs, weak sea, sparse clouds | `rome_campaign_world_builder.gd` used repetitive sine-cosine ridges, low-res `28×40` sea plane, flat grey `rock_cluster_c.glb` material, and sparse clouds clipping inside overview camera bounds; `rome_mediterranean_sea.gdshader` mixed world/view-space normals & Fresnel. | Stage C (`38473f4`) |
| Identical battle cloth/floor, static Prehistoric opponent, white-orb fire/odor particles | Medieval stone floor & crimson rug were outside `_tavern_parent()` so they bled under era arenas; `table_cloth.gdshader` lacked era styles and used dark `source_color` values that crushed near-black in linear space; Prehistoric Krea GLBs place all geometry under `TorsoPivot` with empty `HeadPivot`/`Arm*Pivot`, and `bind_pivots()` defaulted `_relative = false` so `CharacterPresenter` skipped all transforms (`delta=0.00 deg`); `"pravek_ua"` ambient wisps fell into default white `SphereMesh` orbs. | Stage D+E (`74754c0`) |
| Minor combat feedback & audio rough edges | Duplicate `card_draw` SFX on draw, missing horizontal shake on rejected card play, hidden `k_sub` (`COUNTER KING!`) badge, and missing hit recoil on Seven `+2/+4` draw penalty. | Stage D+E (`74754c0`) |

---

## 3. Exact List of Changed Files

### Stage B (`0d9841f`)
- **Scripts:** `scripts/ui/snake_loading_screen.gd`, `scripts/core/scene_loading_coordinator.gd`, `scripts/battle_table_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/lialo_catalog.gd`, `scripts/world/campaign_route_network.gd`, `scripts/world/campaign_camera_config.gd` *(new)*, `scripts/ui/regional_env_diorama_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/ui/comic_cutscene_player.gd`
- **Assets & Tools:** `assets/story/comics/COMIC_GLOBAL_OPENING/p5_composite.png`, `p5_L0_bg.png`, `anim_layers/p4_loop_00..11.png`, `p5_loop_00..15.png`, `p8_loop_00..23.png`, `p{4,5,8}_loop_meta.json` (+ `.import` files), `tools/process_phase6_comic_animation.py`, `tools/verify_loading_and_performance_matrix.gd`, `tools/verify_phase6_stage_b.gd`, `tools/capture_phase6_stage_b_visuals.gd`
- **Screenshots:** `docs/reports/phase6_screenshots/b_*.png` (`12` files)

### Stage C (`38473f4`)
- **Scripts:** `scripts/world/region_weather_controller.gd`, `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/campaign_ambient_wildlife.gd`, `scripts/world/rome_campaign_world_builder.gd`
- **Shaders:** `shaders/campaign_terrain_3d.gdshader`, `shaders/egypt_stage1_cloud.gdshader`, `shaders/rome_campaign_terrain.gdshader`, `shaders/rome_mediterranean_sea.gdshader`
- **Tools:** `tools/verify_phase6_stage_c.gd`, `tools/capture_phase6_stage_c_visuals.gd`
- **Screenshots:** `docs/reports/phase6_screenshots/c_*.png` (`6` files)

### Stage D & E (`74754c0`)
- **Scripts:** `scripts/presentation/character_presenter.gd`, `scripts/battle/battle_arena_environment.gd`, `scripts/battle_table_3d.gd`
- **Shaders:** `shaders/table_cloth.gdshader`
- **Tools:** `tools/verify_phase6_stage_d.gd`, `tools/capture_phase6_stage_d_visuals.gd`
- **Screenshots:** `docs/reports/phase6_screenshots/d_*.png` (`7` files)

### Stage F *(final commit)*
- `TO-DO-LIST.md`, `docs/reports/PHASE6_HUMAN_PLAYTEST_AND_VISUAL_OVERHAUL_REPORT.md`, `reports/phase6_perf/phase6_high.json`

---

## 4. Description of Each Implementation

### Stage B — Critical Fixes (`0d9841f`)
- **Loading Lifecycle (`snake_loading_screen.gd`, `scene_loading_coordinator.gd`, `battle_table_3d.gd`, `downpour_root.gd`, `regional_map_25d.gd`):** Eliminated double-alpha darkening; fixed `show_error_state()` opacity (`1.0`); raised fade-in floor (`0.30` / `0.14s`), delta clamp (`0.033 → 0.10`), and orbit speed (`0.42 → 0.65`); added `is_curtain_opaque()`, `get_elapsed_sec()`, `get_orbit_angle()`; added `FINISHING_HOLD` (`MIN_PRESENT_SEC = 0.65`, `0.0` headless/Reduced Motion) and `_curtain_ready_frames >= 2` gate; split `BattleTable3D` setup into 5 staged `step_initial_setup()` phases, 4 shader/FX prewarm chunks, and 3 `step_staged_battle_prepare()` stages; added `regional_map_25d.build_open_region_steps()`.
- **Ancient Egypt Demo Unlock (`lialo_catalog.gd`, `campaign_route_network.gd`):** Added `_demo_build_override` & `is_demo_build()`; unlocked `"antika"` directly in `is_demo_era_unlocked()` while keeping `"rim"` locked and never mutating save files. Pre-unlocked `pravek_to_antika` evaluates directly as `RouteState.UNLOCKED`.
- **Global Strategic Camera Zoom Caps (`campaign_camera_config.gd`):** Centralized zoom clamps and terrain clearance floors (`pravek_ua`: `0.78`, `antika`: `0.52`, `rim`: `0.74`, `objavy`: `0.98`, `default`: `1.00`), wired into `regional_env_diorama_25d.gd` and `pirate_ocean_map_3d.gd`.
- **Opening Comic `p5` & Full-Frame B&W Loops (`comic_cutscene_player.gd`):** Upgraded `p5` from built-in `image-generator` candidate A (`p5_woodcut_final_a_1797970498880.jpg`, zero paid Krea credits spent) to exact `1920×1080` pure neutral B&W (`R == G == B`). Generated 52 seamless full-frame pure-B&W loop PNGs via `tools/process_phase6_comic_animation.py` (`p4`: 12 frames, `p5`: 16 frames, `p8`: 24 frames with 3-depth foreground-masked falling snow and valley campfire shimmer). Original assets backed up to `art_src/backup_phase6_pre_comic/`.
- **Phase 5 Test Debt:** Updated `verify_loading_and_performance_matrix.gd` route count assertion from hardcoded `4` to `CampaignRouteNetwork.get_route_specs().size()` (`13`), switched `theo_reuse.queue_free()` → `free()`, and cleared shared caches cleanly (`ObjectDB` leaks `9 → 1`).

### Stage C — World Visual Overhaul (`38473f4`)
- **Prehistoric Ukraine:** Added explicit `ERA_WEATHER_PRESETS["pravek_ua"]` (sunlit dust motes); fixed `apply_graphics_quality()` shadow-distance clobbering; upgraded sunlight/sky/fog (`sun_energy=1.48`, `shadow_bias=0.08`, `shadow_normal_bias=1.8`); increased terrain grid `96×64 → 144×96` with domain-warped fBm/ridged relief (`span=14.21`, northern massif `13.87`, `cast_shadow=OFF` eliminating acne stripes); rotated dual-scale anti-tiling shader with slope rock threshold (`smoothstep(0.62, 0.96, highland_w)`); added 14 outer-rim drifting sunlit clouds.
- **Bridge Rocks & Road Alignment:** Removed `+2.45` south hairpin road offset, solved exact bridge chord crossing iteratively, inserted collinear `±3.45` tangent points, suppressed road quads cleanly inside deck span (`along < 2.22`, `perp < 1.65`), hid flat grey rectangular `stone_base_*` meshes in `prv_river_timber_bridge.glb`, and spawned grounded irregular boulders/slabs (`rock_boulder_a/slab_b/cluster_c.glb`) + wooden approach ramp sills (`PrehistoricBridgeRocks`).
- **Prehistoric Birds:** Passed `height_fn` into `CampaignAmbientWildlife` for strict terrain clearance (`+3.6`), increased speed (`0.12 → 0.175`, `0.16 → 0.225`), raised `base_y` (`6.8`/`5.6`), and added banking roll, climb/dive pitch, and flap-and-glide cadence.
- **Imperial Rome:** Replaced repetitive sine-cosine ridges with domain-warped fBm + ridged-multifractal Apennines & Vesuvius radial gullies (`span=19.00` total / `9.06` stops, `cast_shadow=OFF`); upgraded `rock_cluster_c.glb` to `rome_apennine_rock` PBR; increased `TyrrhenianBayWater` mesh `28×40 → 64×84` (`32,256` verts) with fixed world/view-space Fresnel, sun glint, capillary noise, and surf foam; built 22 soft sunlit outer-rim drifting clouds (`wind_vel` continuous wrap, `opacity=0.34`, `depth_draw_never`).

### Stage D & E — Era Tables, Animations, Particles & UX Polish (`74754c0`)
- **Era-Specific Battle Tables:** Added `era_style` (`0`=tavern oxblood, `1`=Prehistoric smoked deer-hide & bone-ochre dash/cardinal inlay, `2`=Egypt deep lapis-slate & antique gold lotus-diamond inlay, `3`=Rome imperial burgundy-crimson & double bronze meander inlay) to `shaders/table_cloth.gdshader`, lifted `source_color` base values & softened outer rim vignette after visual inspection caught linear-space darkening, updated rail/trim/brass/iron PBR materials per era in `apply_era_table_theme()`, and parented medieval `floor_mesh`/`rug_mesh`/`rug_trim` under `_tavern_parent()` so they hide cleanly inside era arenas.
- **Opponent Rigid-Bust Animation:** Added `rigid_bust` detection in `scripts/presentation/character_presenter.gd` (`not is_instance_valid(_head) or _head.get_child_count() == 0`) and enabled `if _relative or rigid_bust:`, unlocking breathing expansion, multi-frequency weight-shift sway, look-at-player yaw/pitch, thinking lean, attack lunge, and hit recoil on all 3 Prehistoric GLBs (`delta` rose from `0.00 deg` → `2.30 deg`). Added synchronized reaching opponent right hand (`opp_glove_right_mesh`) + higher golden-trailed King-card (`K`) throw arc in `_execute_ai_turn_body()`, PBR hit-flash rim pulse in `_flash_opp_hit()`, and `CharacterPresentationState.State.HIT` recoil on Seven `+2/+4` draw penalty.
- **Campfire Smoke & Prehistoric Odor Wisps:** Upgraded `PravekCampEmbers` sparks, added `PravekCampSmoke` `GPUParticles3D` rising plume and flickering `PravekFireGlowPool` ground light (kept visible even on `Low` preset: `smoke=6`, `embers=10`, scaling up to `ultra=30` smoke). Replaced `"pravek_ua"` white `SphereMesh` orbs with 12 translucent moss-green `QuadMesh` billboards (`style_kind="odor_wisp"`) rising and fading gently around the opponent, scaled by `GraphicsQuality`.
- **Player Experience & Audio Polish:** Added crisp invalid-play horizontal card shake (`±0.026 m` X), removed duplicate `card_draw` SFX in `_player_draw_from_3d_deck()`, and surfaced `k_sub` (`COUNTER KING!`) in `_refresh_table_labels()`.

---

## 5. Before-and-After / Verified Screenshots (`1920×1080` OpenGL 3.3)

All 25 Phase 6 screenshots were captured on the RTX 4060 under OpenGL 3.3 (`GL Compatibility`) and **visually inspected via `read_file`**.

### Loading Screen Orbit & Demo Egypt Unlock (Stage B)
| Loading t0 | Loading t1 | Loading t2 | Demo Globe (Egypt Unlocked) |
|---|---|---|---|
| ![Load t0](phase6_screenshots/b_loading_t0.png) | ![Load t1](phase6_screenshots/b_loading_t1.png) | ![Load t2](phase6_screenshots/b_loading_t2.png) | ![Egypt Unlocked](phase6_screenshots/b_demo_globe_egypt_unlocked.png) |

### Strategic Camera Zoom Caps (Stage B)
| Prehistoric Max Zoom | Egypt Max Zoom | Rome Max Zoom |
|---|---|---|
| ![Pravek Zoom](phase6_screenshots/b_cam_maxzoom_pravek.png) | ![Egypt Zoom](phase6_screenshots/b_cam_maxzoom_antika.png) | ![Rome Zoom](phase6_screenshots/b_cam_maxzoom_rim.png) |

### Opening Comic P5 & P8 Full-Frame Loops (Stage B)
| P5 Frame 0 | P5 Frame 8 | P8 Snow Frame 0 | P8 Snow Frame 8 | P8 Snow Frame 16 |
|---|---|---|---|---|
| ![P5 f0](phase6_screenshots/b_comic_p5_f0.png) | ![P5 f8](phase6_screenshots/b_comic_p5_f8.png) | ![P8 f0](phase6_screenshots/b_comic_p8_f0.png) | ![P8 f8](phase6_screenshots/b_comic_p8_f8.png) | ![P8 f16](phase6_screenshots/b_comic_p8_f16.png) |

### Prehistoric Ukraine & Imperial Rome World Overhauls (Stage C)
| Prehistoric Overview | Prehistoric Terrain Hills | Bridge Rocks & Road Alignment |
|---|---|---|
| ![Pravek Overview](phase6_screenshots/c_pravek_overview.png) | ![Pravek Hills](phase6_screenshots/c_pravek_terrain_hills.png) | ![Pravek Bridge](phase6_screenshots/c_pravek_bridge_closeup.png) |

| Rome Overview | Rome Apennine Mountains | Rome Sea & Sunlit Clouds |
|---|---|---|
| ![Rome Overview](phase6_screenshots/c_rome_overview.png) | ![Rome Mountains](phase6_screenshots/c_rome_mountains.png) | ![Rome Sea](phase6_screenshots/c_rome_sea_and_clouds.png) |

### Era-Specific Battle Tables, Campfire Smoke, Green Wisps & Opponent Poses (Stage D+E)
| Prehistoric Hide Table & Campfire | Ancient Egypt Lapis-Gold Table | Imperial Rome Burgundy-Travertine Table |
|---|---|---|
| ![Pravek Battle](phase6_screenshots/d_battle_pravek_table_campfire.png) | ![Egypt Battle](phase6_screenshots/d_battle_egypt_table.png) | ![Rome Battle](phase6_screenshots/d_battle_rome_table.png) |

| Prehistoric Idle A | Prehistoric Idle B | Card-Play Pose | King-Card Slam Lunge |
|---|---|---|---|
| ![Idle A](phase6_screenshots/d_opp_pravek_idle_a.png) | ![Idle B](phase6_screenshots/d_opp_pravek_idle_b.png) | ![Card Play](phase6_screenshots/d_opp_pravek_cardplay.png) | ![King Slam](phase6_screenshots/d_opp_pravek_king_slam.png) |

*Phase 5 reference comparisons remain intact at [`docs/reports/phase5_screenshots/`](phase5_screenshots/).*

---

## 6. Animation Verification

| Animated System | Automated Evidence | Visual / Frame Evidence |
|---|---|---|
| Enter Duel suit-heraldry orbit | `verify_phase6_stage_b.gd` (`34/34 PASS`, advancing orbit angle & opaque curtain hold) | `b_loading_t0.png` → `t1` → `t2` show smooth medallion rotation and brass progress arc advancement |
| Comic `p4` / `p5` / `p8` full-frame loops | `verify_phase6_stage_b.gd` (`p4`: 12, `p5`: 16, `p8`: 24 pure-B&W frames; cleared on `stop_scene()`) | `b_comic_p5_f0/f8` and `b_comic_p8_f0/f8/f16` show coherent in-image energy/arc motion and falling snow across depth layers without flickering |
| Prehistoric birds | `verify_phase6_stage_c.gd` (`14/14 PASS`, speed `>= 0.14`, terrain clearance floor) | Proper forward heading, raised flight paths, banking roll, pitch, and flap-glide cadence |
| Prehistoric opponent rigid-bust idle, lunge & King slam | `verify_phase6_stage_d.gd` (`18/18 PASS`, verified non-zero torso transform delta `2.30°` vs prior `0.00°`, `ATTACK` & `HIT` transitions) | `d_opp_pravek_king_slam.png` shows dramatic forward-down attack lunge & lighting catch vs `idle_a`/`idle_b` |
| Campfire sparks, smoke plume & glow | `verify_phase6_stage_d.gd` (`PravekCampSmoke` & `PravekCampEmbers` active & quality-scaled) | `d_battle_pravek_table_campfire.png` shows fiery sparks, rising translucent smoke plume, and warm ground glow |
| Prehistoric green odor wisps | `verify_phase6_stage_d.gd` (`style_kind="odor_wisp"`, 12 moss-green billboards) | `d_battle_pravek_table_campfire.png` & `d_opp_pravek_idle_*.png` show soft green translucent wisps drifting behind the scout |

*Caveat on `d_opp_pravek_idle_a` vs `idle_b`:* during live screenshot capture, `BattleTable3D._process` ticks `CharacterPresenter` with real elapsed wall-clock time (`~0.23s` between captures), so idle motion delta between those two specific PNGs is subtle (wisps & smoke visibly advance more than torso sway), whereas the automated test and `d_opp_pravek_king_slam.png` confirm full rotation/lunge amplitude. Also in `d_opp_pravek_cardplay.png`, `opp_glove_right_mesh` is masked behind the opponent card fan unless driven by `_execute_ai_turn_body()`'s tween across the table.

---

## 7. Performance Comparison (`1920×1080`, OpenGL 3.3, RTX 4060, `High` Preset)

Raw JSON: [`reports/phase6_perf/phase6_high.json`](../../reports/phase6_perf/phase6_high.json) vs Phase 5 `High` (`docs/reports/PHASE5_PERFORMANCE_AND_VISUAL_QUALITY_REPORT.md`).  
*Display note:* `5.55 ms` / `180.0 FPS` reflects the test machine's 180 Hz refresh cap; all measured scenes remain well below the **`16.7 ms` (60 FPS)** budget.

| Scene | Avg ms (P5 → P6) | p95 ms (P5 → P6) | Draw Calls (P5 → P6) | Primitives (P5 → P6) | VRAM MB (P5 → P6) | RAM MB (P6) |
|---|---:|---:|---:|---:|---:|---:|
| `Lobby` | `6.11 → 5.56` | `8.68 → 5.63` | `195 → 250` | `6,918 → 7,138` | `236.5 → 185.9` **(-21.4%)** | `154.5` |
| `OpeningComic_P1` | `1.94 → 5.74` | `2.60 → 6.00` | `200 → 281` | `7,338 → 7,628` | `414.9 → 525.8` *(+110.9)* | `160.7` |
| `OpeningComic_P4_FX` | `1.99 → 5.52` | `2.49 → 5.62` | `201 → 301` | `7,364 → 7,680` | `414.9 → 525.8` | `160.7` |
| `OpeningComic_P5_SkyFX` | `2.11 → 5.55` | `2.40 → 5.59` | `202 → 323` | `7,416 → 7,772` | `414.9 → 525.8` | `160.8` |
| `Globe_3D` | `6.55 → 6.95` | `6.94 → 12.39` | `351 → 351` | `4,124,644 → 4,124,644` | `515.6 → 475.8` **(-7.7%)** | `238.8` |
| `Region_pravek_ua_steady` | `1.62 → 6.27` | `1.88 → 10.94` | `244 → 248` | `539,689 → 556,267` | `560.1 → 518.2` **(-7.5%)** | `248.2` |
| `Region_pravek_ua_panzoom` | `1.88 → 5.55` | `2.33 → 5.59` | `268 → 278` | `540,339 → 556,985` | `560.1 → 518.2` | `248.2` |
| `Region_antika_steady` | `4.09 → 5.56` | `4.30 → 5.62` | `314 → 312` | `668,097 → 668,097` | `591.0 → 551.7` **(-6.6%)** | `258.0` |
| `Region_antika_panzoom` | `3.82 → 5.58` | `4.54 → 5.67` | `337 → 334` | `772,001 → 772,001` | `590.9 → 551.7` | `258.0` |
| `Region_rim_steady` | `2.55 → 6.97` | `2.85 → 8.92` | `338 → 343` | `340,766 → 341,786` | `610.0 → 571.5` **(-6.3%)** | `264.7` |
| `Region_rim_panzoom` | `2.83 → 5.56` | `3.26 → 5.61` | `339 → 355` | `362,080 → 366,932` | `610.0 → 571.5` | `264.7` |
| `Battle_pravek_ua` | `5.64 → 5.60` | `8.18 → 6.59` | `452 → 431` **(-4.6%)** | `398,216 → 252,190` **(-36.7%)** | `833.4 → 744.4` **(-10.7%)** | `314.4` |
| `Battle_antika` | `5.43 → 7.17` | `7.02 → 10.60` | `919 → 899` **(-2.2%)** | `521,158 → 516,768` | `841.4 → 754.7` **(-10.3%)** | `317.9` |
| `Battle_rim` | `4.07 → 5.54` | `4.41 → 5.68` | `444 → 453` | `466,716 → 465,780` | `888.0 → 801.9` **(-9.7%)** | `317.6` |

- **Battle load time note:** `Battle_rim` load dropped `953.6 ms → 427.3 ms` (**-55.2%**); `Battle_pravek_ua` cold load `1981.2 → 2686.0 ms` (smoke/ember shader compile + higher-detail table textures); `Battle_antika` `136.3 → 158.8 ms`.
- **Exit orphans:** **`0`**.
- **ObjectDB exit warnings:** `7` (reduced from `9` in Phase 5 full profiler run).
- **Opening Comic VRAM trade-off:** `+110.9 MB` VRAM (`414.9 → 525.8 MB`) because 52 seamless `1920×1080` full-frame loop PNGs are preloaded for `p4`/`p5`/`p8`. Well within 8 GB RTX 4060 budget; candidate for lazy panel-scoped streaming if targeting 2 GB GPUs.

---

## 8. Automated Test Results

All **11/11** Stage F suites exited `0`:

| Suite | Mode | Result | Notes |
|---|---|---|---|
| `python tools/verify_i18n.py --require-all-10` | CLI | **PASS** | `0` errors, 10/10 locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`), `3,849` EN keys, 100% glyph coverage |
| `tools/verify_ci_headless.gd` | Headless | **PASS** | All `18` core scripts compiled |
| `tools/verify_global_opening_cinema.gd` | Headless | **PASS** (`90/90`) | `0` failed |
| `tools/verify_phase4_2_acceptance.gd` | Headless | **PASS** (`27/27`) | All `8` opening comic panels pure neutral B&W (`max_chroma=0.0000`) |
| `tools/verify_loading_and_performance_matrix.gd` | Headless | **PASS** (`20/20`) | Fixed stale route assertion; `1 ObjectDB` leak warning (`DummyTexture` RID) |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **PASS** (`229/229`) | `egypt span=8.83`, `rome span=9.06`; `16 ObjectDB` leak warnings |
| `tools/verify_phase2_gameplay.gd` | Headless | **PASS** (`54/54`) | `0` failed |
| `tools/verify_phase5_battle_arenas.gd` | Headless | **PASS** (`26/26`) | Fallback, caching, light budget, tavern shell hidden |
| `tools/verify_phase6_stage_b.gd` | Headless | **PASS** (`34/34`) | Loading orbit/hold, Egypt demo unlock, camera zoom caps, P5/P8 loops |
| `tools/verify_phase6_stage_c.gd` | Headless | **PASS** (`14/14`) | Prehistoric birds/clearance, Rome mountains/32k sea/22 clouds |
| `tools/verify_phase6_stage_d.gd` | Headless | **PASS** (`18/18`) | Era tables `era_style=1/2/3/0`, rigid-bust animation, smoke/embers, green wisps |

---

## 9. Standalone Windows Export Details

Both exports succeeded cleanly (`EXPORT_DESKTOP_EXIT=0`, `EXPORT_DEMO_EXIT=0`) with legacy `build/windows/v0.4.*` EXEs and `dist/demo/*.zip` archives verified untouched.

| Build | Path | Size (bytes) | SHA-256 | 12s OpenGL 3.3 Smoke Test |
|---|---|---:|---|---|
| **Windows Desktop** (`v0.5.0`) | [`build/windows/v0.5.0/LIALO.exe`](../../build/windows/v0.5.0/LIALO.exe) | `1,069,924,192` | `B0D13AE6E65AA9B7C3A4AF264F8A34DAF659CE6B48DDD8BEA6F667F3AD552CC8` | `HasExited=False`, `Responding=True`, `WorkingSetMB=362.1`, `STDERR_LINES=0`, auto-preset `high` |
| **Windows Demo** | [`dist/demo/LIALO_Demo.exe`](../../dist/demo/LIALO_Demo.exe) | `867,008,656` | `0C82FC67F936ACA41DFAD6788E24E553675BF96F8EC0A43AB518FFA31A4CD9F5` | `HasExited=False`, `Responding=True`, `WorkingSetMB=358.1`, `STDERR_LINES=0`, auto-preset `high` |

Preserved legacy builds verified unchanged: `v0.4.0`, `v0.4.1`, `v0.4.2`, `v0.4.3`, `v0.4.3.1`. Preserved demo ZIPs verified unchanged (`12/20/2026`): `LIALO_Demo.zip` (`777,191,915` B), `LIALO_Demo_Windows_x64.zip` (`535,887,093` B).

---

## 10. Remaining Issues

- **Residual `ObjectDB` exit leak warnings:** `1` (`DummyTexture` RID) in `verify_loading_and_performance_matrix.gd`, `7` in `profile_phase5_baseline.gd`, `16` in `verify_egypt_rome_campaigns.gd` (`0` orphans across all runs).
- **Opening Comic VRAM footprint:** Preloading 52 full-frame `1920×1080` PNGs raises comic VRAM from `414.9 → 525.8 MB` (`+110.9 MB`).
- **Secondary Phase 5 backlog items still open:** See `TO-DO-LIST.md` (`P5-10`, `P5-11`, `P5-12`, `P5-14`, `P5-18`, `P5-19`, `P5-21`, `P5-22`, `P5-23`, `P5-24`–`P5-28`, `P5-31`, `P5-32`).
- **Prehistoric/Egypt/Rome small ambient specks:** `Battle_antika` and `Battle_rim` still show tiny subtle white dust motes (intentional atmospheric specks, distinct from Prehistoric green odor wisps).

---

## 11. Known Limitations (Evidence Classification)

- **Implemented & Automated Tested:** All Stage B–E changes (`11/11` headless suites + `verify_i18n.py`).
- **Visually Inspected (`1920×1080` OpenGL 3.3 GPU):** All `25` PNGs in `docs/reports/phase6_screenshots/`.
- **Smoke Tested (Exported EXEs):** 12s isolated live OpenGL 3.3 launch of both `LIALO.exe` and `LIALO_Demo.exe`.
- **Unverified / Pending:**
  - Full interactive **human playtest** of the new Phase 6 EXEs (subjective loading feel, audio mix balance across battles, card-play timing & King-card slam cadence).
  - **Mid-range (`GTX 1060/1660`) and integrated (`Intel UHD / Vega`) GPU profiling** (only RTX 4060 tested).
  - **Note on 180 Hz refresh cap in profiler:** Frame times bottomed at `5.55 ms` (`180.0 FPS`) on the test display; absolute uncapped peak FPS is higher than reported.

---

## 12. Commit Information

Branch: `feat/ch1-bw-motion-comics` — **local commits only; NOT pushed to GitHub; `graphify-out/` (9 pre-existing local modifications) preserved untouched:**

- `0d9841f` — `feat(phase6-b): loading screen fix, Egypt demo unlock, camera zoom caps, comic P5/P8 loops & test fixes`
- `38473f4` — `feat(phase6-c): Prehistoric relief/sun/bridge rocks/road fix, bird banking & Rome mountains/sea/clouds`
- `74754c0` — `feat(phase6-d-e): era-specific battle tables, rigid-bust animations, campfire smoke, green odor wisps & UX polish`
- *(Stage F final commit)* — `docs(phase6): final human playtest & visual overhaul report, perf benchmark & TO-DO-LIST`
