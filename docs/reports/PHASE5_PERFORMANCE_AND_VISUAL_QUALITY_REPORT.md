# LIALO — Phase 5 Performance & Visual Quality Implementation Report

> **Date:** 2026-12-22  
> **Branch:** `feat/ch1-bw-motion-comics` *(NOT pushed to GitHub per task directive)*  
> **Hardware Reference:** Intel Core i5-12400F (12 threads), NVIDIA GeForce RTX 4060 (8188 MiB), Windows `10.0.26300`  
> **Engine / Renderer:** Godot `4.7.2-stable (official)` — `GL Compatibility` (`OpenGL API 3.3.0 NVIDIA 610.88`)  
> **Base Resolution:** `1920×1080` (`LIALO_TEST_PROFILE_DIR` isolated; `%APPDATA%` saves untouched)

---

## 1. Initial Repository and Branch State

- Active branch: `feat/ch1-bw-motion-comics`
- Starting HEAD: `3058e9c` (`feat(phase5-w1): P5-01/02/06/07/09/20 theme, pins, staged loading, audio & lobby fix`)
- Separate `main` branch verified at: `ef255ea` (`chore(video): set up Reels Studio ...` atop `e49324c` `EGYPT_HORIZON_TODO`). Not merged; Git history untouched.
- Pre-existing local modifications preserved untouched (**never edited, reset, cleaned, or staged**): 9 files under `graphify-out/` (`.graphify_build_state.json`, `.graphify_labels.json.sig`, `.graphify_labels.pending.json`, `.graphify_partition_cache.json`, `GRAPH_REPORT.md`, `cache/stat-index.json`, `graph.html`, `graph.json`, `manifest.json`).
- Local commits created on `feat/ch1-bw-motion-comics` (no push to `origin`):
  - `efe90ff` — `perf(phase5-a): 4-tier GraphicsQuality, asset caching, LOD & wildlife orientation fix`
  - `5258d4b` — `feat(phase5-bc): cohesive B&W comic p2-p5 + ink FX, SUIT_HERALDRY loader & 3 era 3D battle arenas`

---

## 2. Features Found Already Implemented

Before editing, inspection of `3058e9c` and `TO-DO-LIST.md` confirmed these Phase 5 items were already implemented:

| ID | Feature | Status at Start |
|---|---|---|
| `P5-01` | Egypt dev-unlock restoration & travel failure panel | Implemented (`3058e9c`) |
| `P5-02` | Roman progression pin projection sync (`camera_updated` signal) | Implemented (`3058e9c`) |
| `P5-06` | Staged activation in `GlobeTravelTransition`, `RegionalEnvDiorama25D`, `_launch_battle_async()` | Implemented (`3058e9c`) |
| `P5-07` | `Obsidian Slate & Suit-Heraldry` tokens in `LialoTheme` | Implemented (`3058e9c`) |
| `P5-09` | Unified `GameAudio` dual-deck BGM + `pravek_ua` music config + comic handoff | Implemented (`3058e9c`) |
| `P5-20` | Lobby card entrance pop-in fix | Implemented (`3058e9c`) |

Features found **missing or incomplete** and therefore implemented in this cycle:
- `P5-29` — 4-tier scalable `GraphicsQuality` (`Ultra` missing; no foliage/wildlife/draw-dist/MSAA/anisotropy scaling; no Options UI selector).
- `P5-16` — Prehistoric backwards-flying birds (`signf(spd)` missing in `CampaignAmbientWildlife.step()`).
- `P5-03`, `P5-04`, `P5-05` — Opening comic `p2`/`p3`/`p4` style mismatch vs `p1`/`p6`/`p8`, procedural cyan overlays on `p4`/`p5`, blank 76-byte `p5_L1_mid.png` / `p5_L2_fx.png`.
- `P5-08` — Enter Duel loading screen (`SnakeLoadingScreen`) still used legacy brown/gold Ouroboros styling; `GlobeTravelTransition` used a separate brown/gold HUD card.
- `P5-30` — Era-specific 3D battle environments (`EraEnvironmentDirector` only tinted fog/rim light inside the single shared tavern).

---

## 3. Actual Performance Baseline

Measured via `tools/profile_phase5_baseline.gd` in live windowed OpenGL 3.3 (`1920×1080`, VSync disabled for uncapped measurement, RTX 4060, `reports/phase5_perf/baseline_before.json`) **before** any optimization edits:

| Scene | Load (ms) | Avg FPS | Avg (ms) | p50 (ms) | p95 (ms) | Max (ms) | Draw Calls | Objects | Primitives | VRAM (MB) | RAM (MB) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `Lobby` | 8304.0 | 353.0 | 2.83 | 2.76 | 3.57 | 5.62 | 216 | 559 | 6,926 | 238.9 | 152.4 |
| `OpeningComic_P1` | 1454.4 | 527.9 | 1.89 | 1.85 | 2.15 | 2.52 | 223 | 774 | 7,356 | 290.9 | 158.4 |
| `Globe_3D` | 7097.2 | 149.0 | 6.71 | 6.68 | 7.44 | 8.11 | 351 | 471 | 4,124,644 | 518.0 | 269.3 |
| `Region_pravek_ua_steady` | 2417.8 | 245.0 | 4.08 | 4.04 | 4.64 | 5.61 | 244 | 475 | 539,689 | 562.5 | 278.2 |
| `Region_pravek_ua_panzoom` | 0.0 | 443.7 | 2.25 | 2.06 | 2.82 | 4.06 | 296 | 529 | 540,877 | 562.5 | 278.2 |
| `Region_antika_steady` | 5176.7 | 128.4 | 7.79 | 4.90 | **25.06** | **27.05** | 318 | 622 | 678,033 | 593.1 | 287.9 |
| `Region_antika_panzoom` | 0.0 | 208.3 | 4.80 | 4.73 | 5.67 | 5.94 | 340 | 644 | 772,163 | 593.0 | 287.9 |
| `Region_rim_steady` | 2846.3 | 128.5 | 7.78 | 8.05 | 10.09 | 10.31 | 339 | 735 | 340,778 | 611.9 | 294.2 |
| `Region_rim_panzoom` | 0.0 | 214.8 | 4.65 | 4.41 | 5.70 | 6.48 | 351 | 747 | 367,016 | 611.9 | 294.2 |
| `Battle_pravek_ua` | 10333.4 | 216.1 | 4.63 | 4.52 | 5.57 | 5.89 | 529 | 1,185 | 497,942 | 799.9 | 331.4 |
| `Battle_antika` | 1056.4 | 198.1 | 5.05 | 4.93 | 5.84 | 6.07 | **985** | 1,491 | 634,376 | 801.3 | 333.3 |
| `Battle_rim` | 1699.9 | 240.8 | 4.15 | 4.00 | 4.59 | 6.15 | 553 | 1,216 | 554,008 | 843.3 | 332.3 |

*Measurement note:* Godot's `Performance.TIME_PROCESS` monitor retains stale values from preceding load frames when `frame_post_draw` loops tightly; wall-clock `avg_ms` / `p50_ms` / `p95_ms` / `max_ms` are therefore used as primary frame-time metrics. Exit orphan nodes: `0`. Exit leak warning: `9 ObjectDB instances`.

---

## 4. Identified Bottlenecks

1. **Un-cached GLB `SurfaceTool` rebuilding on every campaign map open:** `CampaignAssetRegistry.build_split_multimesh_parts()` re-instantiated and re-extracted triangles from every tree/rock/vegetation GLB on every region entry, causing `2.4s–5.2s` map load times and `Region_antika_steady` p95 spikes (`25.06 ms`).
2. **Missing distance culling & over-shadowed foliage:** MultiMesh vegetation clutter (`veg_*`), rocks, and trees had no `visibility_range_end`, and both static trunks and wind foliage always cast shadows regardless of graphics tier.
3. **Excessive active lights in `BattleTable3D`:** Tree diagnostics reported **12 total `Light3D` nodes** (10 in the main battle world + 2 in an `own_world_3d` victory crown SubViewport), exceeding OpenGL 3.3 Compatibility's 8-light single-pass budget.
4. **High `Battle_antika` draw-call count (`985`):** Unbatched opponent/relic surfaces pushed `antika` draw calls nearly 2× higher than `pravek_ua` (`529`) and `rim` (`553`).
5. **Redundant per-frame work:** `RegionalEnvDiorama25D._apply_camera_transform()` re-emitted `camera_updated` unconditionally inside `get_landmark_projection()`. `DownpourRoot._process()` called `get_node_or_null("LogoTitle")` / `"LogoShadow"` every frame.
6. **Backwards-flying birds (`P5-16`):** `CampaignAmbientWildlife.step()` omitted `signf(spd)` when computing tangent heading (`atan2(dx, dz)`), causing half of orbiting birds to fly backwards.

---

## 5. Optimizations Implemented

- **`scripts/world/campaign_asset_registry.gd`:** Added `_split_parts_cache` keyed by `(res_path, era_id, extra_strength, is_low_veg)` plus `clear_runtime_caches()`. Eliminates redundant `SurfaceTool` mesh extraction on region re-entry.
- **`scripts/world/campaign_biome_populator.gd`:** Added `foliage_density_mult`, `draw_dist_mult`, and `shadow_quality` support; applied `visibility_range_end` (`68–135 * draw_dist_mult`) with margins on grass, shrubs, rocks, and trees; gated tree trunk shadows at `shadow_quality >= 1` and wind foliage shadows at `shadow_quality >= 2`.
- **`scripts/world/campaign_ambient_wildlife.gd`:** Fixed bird tangent orientation with `dir_sgn := -1.0 if spd < 0.0 else 1.0` (`P5-16`) and scaled wildlife counts by `density_mult`.
- **`scripts/ui/regional_env_diorama_25d.gd`:** Added dirty-check guard in `_apply_camera_transform()` (no redundant `camera_updated` emissions when zoom/pan unchanged) and wired `apply_graphics_quality(cfg)` (MSAA, anisotropy, shadow distance/blur, camera `far`, foliage/wildlife density).
- **`scripts/downpour_root.gd`:** Cached Lobby logo child nodes (`LogoTitle`, `LogoShadow`) guarded with `has_meta()`; wired `_apply_graphics_quality_all()` at startup and on live preset changes.
- **`scripts/battle_table_3d.gd` & `scripts/battle/battle_arena_environment.gd`:** Wrapped tavern architecture/lights/particles inside `TavernArenaShell` so switching to an era arena disables **all hidden tavern lights and dust particles** (cutting active main-world lights to `7–8` single-pass GL Compatibility) and skips hidden tavern `_process()` animation loops. All era arena static geometry is merged via `MeshBatchHelper.merge_static_meshes(..., false)`.

---

## 6. Before-and-After Performance Measurements (`1920×1080`, OpenGL 3.3, RTX 4060, `High` Preset)

> *Transparency note:* The final `High` run enables **higher visual quality** than the initial baseline (`MSAA 2X`, `8X` anisotropic filtering, `2048px` directional shadow atlas). Cold-vs-warm OS/GPU shader caching also accounts for part of the dramatic `load_ms` reduction; steady-state frame times (`avg_ms`, `p95_ms`), draw calls, and primitives are the cleanest apples-to-apples comparisons.

| Scene | Avg ms (Before → After) | p95 ms (Before → After) | Draw Calls (Before → After) | Primitives (Before → After) | Load ms (Before → After) | VRAM MB (Before → After) |
|---|---:|---:|---:|---:|---:|---:|
| `Lobby` | `2.83 → 6.11` *(+115.9%)* | `3.57 → 8.68` | `216 → 195` **(-9.7%)** | `6,926 → 6,918` | `8304.0 → 902.5` **(-89.1%)** | `238.9 → 236.5` |
| `OpeningComic_P1` | `1.89 → 1.94` *(+2.6%)* | `2.15 → 2.60` | `223 → 200` **(-10.3%)** | `7,356 → 7,338` | `1454.4 → 314.5` **(-78.4%)** | `290.9 → 414.9` |
| `OpeningComic_P4_FX` *(new)* | `1.99 ms` *(503.7 FPS)* | `2.49 ms` | `201` | `7,364` | `—` | `414.9` |
| `OpeningComic_P5_SkyFX` *(new)* | `2.11 ms` *(474.5 FPS)* | `2.40 ms` | `202` | `7,416` | `—` | `414.9` |
| `Globe_3D` | `6.71 → 6.55` **(-2.4%)** | `7.44 → 6.94` **(-6.7%)** | `351 → 351` | `4,124,644 → 4,124,644` | `7097.2 → 1239.0` **(-82.5%)** | `518.0 → 515.6` |
| `Region_pravek_ua_steady` | `4.08 → 1.62` **(-60.3%)** | `4.64 → 1.88` **(-59.5%)** | `244 → 244` | `539,689 → 539,689` | `2417.8 → 409.9` **(-83.0%)** | `562.5 → 560.1` |
| `Region_pravek_ua_panzoom` | `2.25 → 1.88` **(-16.4%)** | `2.82 → 2.33` **(-17.4%)** | `296 → 268` **(-9.5%)** | `540,877 → 540,339` | `—` | `562.5 → 560.1` |
| `Region_antika_steady` | `7.79 → 4.09` **(-47.5%)** | `25.06 → 4.30` **(-82.8%)** | `318 → 314` **(-1.3%)** | `678,033 → 668,097` | `5176.7 → 743.4` **(-85.6%)** | `593.1 → 591.0` |
| `Region_antika_panzoom` | `4.80 → 3.82` **(-20.4%)** | `5.67 → 4.54` **(-19.9%)** | `340 → 337` **(-0.9%)** | `772,163 → 772,001` | `—` | `593.0 → 590.9` |
| `Region_rim_steady` | `7.78 → 2.55` **(-67.2%)** | `10.09 → 2.85` **(-71.8%)** | `339 → 338` **(-0.3%)** | `340,778 → 340,766` | `2846.3 → 399.9` **(-86.0%)** | `611.9 → 610.0` |
| `Region_rim_panzoom` | `4.65 → 2.83` **(-39.1%)** | `5.70 → 3.26` **(-42.8%)** | `351 → 339` **(-3.4%)** | `367,016 → 362,080` | `—` | `611.9 → 610.0` |
| `Battle_pravek_ua` *(new arena)* | `4.63 → 5.64` *(+21.8%)* | `5.57 → 8.18` | `529 → 452` **(-14.6%)** | `497,942 → 398,216` **(-20.0%)** | `10333.4 → 1981.2` **(-80.8%)** | `799.9 → 833.4` |
| `Battle_antika` *(new arena)* | `5.05 → 5.43` *(+7.5%)* | `5.84 → 7.02` | `985 → 919` **(-6.7%)** | `634,376 → 521,158` **(-17.8%)** | `1056.4 → 136.3` **(-87.1%)** | `801.3 → 841.4` |
| `Battle_rim` *(new arena)* | `4.15 → 4.07` **(-1.9%)** | `4.59 → 4.41` **(-3.9%)** | `553 → 444` **(-19.7%)** | `554,008 → 466,716` **(-15.8%)** | `1699.9 → 953.6` **(-43.9%)** | `843.3 → 888.0` |

- **60 FPS / 16.7 ms Target on RTX 4060 (`1920×1080`, `High`):** **ACHIEVED** in every measured scene (`1.62 ms – 6.55 ms` avg, `1.88 ms – 8.68 ms` p95; `152.7 – 617.0 FPS` uncapped).
- Mid-range (`GTX 1060/1660`) and integrated (`Intel UHD / Vega`) hardware: **Unverified until measured on target hardware.**

---

## 7. Graphics Profiles and Their Behavior (`P5-29`)

Extended `scripts/core/graphics_quality.gd` to 4 OpenGL 3.3 Compatibility-safe tiers (`low`, `medium`, `high`, `ultra` + `auto`), persisted in `Catalog` options and exposed via a live `Graphics` dropdown in `LobbyOptions3D` (`options_graphics_4tier.png`):

| Parameter | Low | Medium | High | Ultra |
|---|---:|---:|---:|---:|
| `render_scale` (3D only; 2D always native) | `0.75` | `0.88` | `1.00` | `1.00` |
| `shadow_quality` | `0` (Off) | `1` (Soft) | `2` (Sharp) | `3` (Ultra) |
| `directional_shadow_size` | `512` | `1024` | `2048` | `2048` |
| `shadow_distance_mult` | `0.55` | `0.80` | `1.00` | `1.25` |
| `anisotropy_level` | `0` (Off) | `2` (4×) | `3` (8×) | `4` (16×) |
| `msaa_3d` | `0` (Off) | `0` (Off) | `1` (2×) | `2` (4×) |
| `foliage_density_mult` | `0.45` | `0.75` | `1.00` | `1.25` |
| `wildlife_density_mult` | `0.35` | `0.70` | `1.00` | `1.25` |
| `particle_budget_mult` | `0.25` | `0.60` | `1.00` | `1.35` |
| `draw_dist_mult` | `0.65` | `0.85` | `1.00` | `1.25` |
| `high_fx` / `screen_vfx` | `false` | `true` | `true` | `true` |

**Measured RTX 4060 `1920×1080` OpenGL 3.3 Preset Comparison (`avg_ms / avg_fps`):**

| Scene | Low | Medium | High | Ultra |
|---|---:|---:|---:|---:|
| `Lobby` | `2.14ms / 466.5` | `4.09ms / 244.2` | `6.11ms / 163.8` | `6.95ms / 143.9` |
| `Globe_3D` | `6.76ms / 148.0` | `8.95ms / 111.8` | `6.55ms / 152.7` | `7.78ms / 128.6` |
| `Region_pravek_ua_steady` | `2.43ms / 412.1` | `1.57ms / 635.2` | `1.62ms / 617.0` | `1.89ms / 529.9` |
| `Region_antika_steady` | `3.96ms / 252.8` | `3.92ms / 254.8` | `4.09ms / 244.5` | `4.14ms / 241.7` |
| `Region_rim_steady` | `3.04ms / 329.1` | `2.46ms / 406.2` | `2.55ms / 392.3` | `2.67ms / 374.2` |
| `Battle_pravek_ua` | `3.26ms / 307.2` | `7.76ms / 128.9` | `5.64ms / 177.2` | `3.46ms / 289.2` |
| `Battle_antika` | `4.58ms / 218.5` | `4.59ms / 218.0` | `5.43ms / 184.2` | `5.26ms / 190.3` |
| `Battle_rim` | `4.02ms / 248.8` | `3.98ms / 251.3` | `4.07ms / 245.8` | `3.74ms / 267.4` |

![Options 4-Tier Graphics](phase5_screenshots/options_graphics_4tier.png)

---

## 8. Intro Artwork and Animation Changes (`P5-03`, `P5-04`, `P5-05`)

- **Preserved untouched:** `p1`, `p6` (plus extracted comets), `p7` (parity verified), `p8`.
- **Zero paid Krea credits spent.** Panels `p2`, `p3`, `p4` were regenerated using built-in `image-generator` referencing `p1`/`p5`/`p8` and post-processed via `tools/process_phase5_comic_assets.py` to exact `1920×1080` pure neutral B&W (`R == G == B`, `max_chroma == 0`), matching black density and cross-hatched woodcut engraving linework.
  - **`p2`:** Dark vaulted candlelit horologist study with starry mountain night window (replaces flat daylight room).
  - **`p3`:** Brooding monumental carved stone mountain-ridge observatory-temple beneath pitch-black starry cosmos (replaces Victorian cottage tower).
  - **`p4`:** Nocturnal dome interior matching `p5`'s exact console, flywheel, cage lamps, wrench, and lever silhouette with starry night sky through the dome slit.
- **Hand-inked B&W frame-by-frame FX (`P5-04`):** Replaced **all** procedural cyan `draw_circle`/`draw_polyline` overlays for `lens_sparks` (`p4`) and `dome_arc_pulse` (`p5`) with 5 pure B&W carved-ink RGBA sprite frames each (`anim_layers/p4_ink_spark_0..4.png`, `anim_layers/p5_ink_arc_0..4.png`), stepped at `9.5 fps` (freezing cleanly on frame 0 under `Reduced Motion`).
- **Panel 5 coherent full-sky animation (`P5-05`):** Replaced the 76-byte blank `p5_L1_mid.png` with a `1920×1080` horizontally seamless nocturnal engraved cloud-and-star sky plate drifting continuously behind a clean RGBA foreground dome/console/operator cutout mask (`p5_L2_fg.png`), eliminating daylight contrast mismatch and flickering patches.
- **Import quality:** Enabled `mipmaps/generate=true` and `compress/high_quality=true` on 16 comic `.import` files and reimported cleanly.
- **Obsidian Slate chrome:** Updated `Continue to Campaign ▸` button on `p8` to `LialoTheme` Obsidian Slate styling.

| Panel 2 (Horologist) | Panel 3 (Observatory-Temple) |
|---|---|
| ![P2](phase5_screenshots/comic_p2_horologist.png) | ![P3](phase5_screenshots/comic_p3_observatory.png) |

| Panel 4 (Console + B&W Sparks) | Panel 5 (Drifting Night Sky + B&W Arcs) |
|---|---|
| ![P4](phase5_screenshots/comic_p4_console_ink_fx.png) | ![P5](phase5_screenshots/comic_p5_sky_ink_fx.png) |

![P8 Continue](phase5_screenshots/comic_p8_continue_slate.png)

---

## 9. Loading-Screen Changes (`P5-08`)

- Added `VisualMode.SUIT_HERALDRY` as the default mode in `scripts/ui/snake_loading_screen.gd` (preserving `LIVE_OUROBOROS` and `STATIC_FALLBACK` for backward compatibility).
- Built a pure `CanvasItem` Obsidian Slate radial vignette backdrop (zero shader stall, zero `GradientTexture2D` outer clamp artifact), centered `assets/lobby/title_lialo.png` logo with subtle breathing scale, pewter/silver geometric compass ring with advancing antique-brass progress arc, and **4 pixel-exact orbiting official transparent suit emblems** (`SuitIdentityRegistry`: Heart, Leaf, Acorn, Bell) inside color-rimmed medallions.
- Preserves honest progress reporting (real stage text + determinate progress only when known, sweeping indeterminate bar otherwise — never fake percentages) and clean `Reduced Motion` freezing.
- Harmonized `GlobeTravelTransition`'s travel card and progress bar to matching `LialoTheme` Obsidian Slate tokens.

| Enter Duel Loading (25%) | Enter Duel Loading (72%) |
|---|---|
| ![Load 25](phase5_screenshots/loading_enter_duel_25.png) | ![Load 72](phase5_screenshots/loading_enter_duel_72.png) |

---

## 10. Battle Environment Changes for Each Era (`P5-30`)

Implemented a reusable, data-driven arena system (`scripts/battle/battle_arena_environment.gd` + `scripts/battle/era_environment_director.gd`) mounted via `EraBattleArenaMount` inside `BattleTable3D` alongside `TavernArenaShell` (**zero duplication of battle logic; table geometry, felt, card faces/sizes, opponent rig, camera presets, and HUD untouched**):

- **Protected gameplay clearance box:** `x ∈ [-2.35, 2.35], y ∈ [0.0, 2.75], z ∈ [-2.25, 3.15]` — zero arena geometry intrudes into cards/table/sightlines.
- **Caching & safe fallback:** Built arena shells are cached as `ArenaShell_<id>` children; switching eras hides inactive shells, lights, and particles. Unknown/missing/failed eras automatically fall back to `TavernArenaShell` (`used_fallback = true`). Explicit `arena_override` supported in `stage_data`.
- **1. Prehistoric Ukraine (`pravek_ua`) — Mammoth-Bone Camp:** Packed-earth floor, hide rugs, curved hide-and-timber tent ribs, crossed mammoth-tusk archway opening to twilight steppe ridge & pine silhouettes, stone-ringed hearth campfire with additive flame core + shader flames + rising embers, grounded `prv_bone_totem_shelter.glb`, `prv_drying_rack_frame.glb`, `rock_boulder_a.glb`, `rock_slab_b.glb`.
- **2. Ancient Egypt (`antika`) — Sandstone Temple Sanctum:** Battered limestone ashlar walls & flagstone floor (`egypt_limestone_ashlar_*`, `egypt_flagstone_road_*`, `egypt_lapis_gold_frieze_*`), fluted lotus-capital sandstone columns with lapis/gold collars, 3D sculpted **winged solar disc** portal & geometric relief (zero AI pseudo-text), blazing bronze tripod oil braziers, offering amphorae plinths, and golden dust motes.
- **3. Imperial Rome (`rim`) — Imperial Praetorium Atrium:** Cool pale carved marble/travertine colonnade & semicircular Roman barrel arches, coffered cedar ceiling beams, crimson-and-gold legionary **vexillum** banners, gold-trimmed **scutum** shields with pilum spears, blazing bronze braziers, and moody twilight Roman aqueduct/triumphal arch horizon (`rome_aqueduct_span.glb`, `rome_triumphal_arch.glb`).

| Prehistoric Ukraine | Ancient Egypt | Imperial Rome |
|---|---|---|
| ![Pravek](phase5_screenshots/battle_arena_pravek_ua.png) | ![Egypt](phase5_screenshots/battle_arena_antika.png) | ![Rome](phase5_screenshots/battle_arena_rim.png) |

---

## 11. Files and Scenes Modified

- **New scripts & tools:** `scripts/battle/battle_arena_environment.gd`, `tools/profile_phase5_baseline.gd`, `tools/process_phase5_comic_assets.py`, `tools/verify_phase5_battle_arenas.gd`, `tools/capture_phase5_visuals.gd`
- **Modified scripts:** `scripts/core/graphics_quality.gd`, `scripts/lialo_catalog.gd`, `scripts/lobby_options_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/campaign_asset_registry.gd`, `scripts/world/campaign_biome_populator.gd`, `scripts/world/campaign_ambient_wildlife.gd`, `scripts/ui/snake_loading_screen.gd`, `scripts/world/globe_travel_transition.gd`, `scripts/ui/comic_cutscene_player.gd`, `scripts/core/suit_identity_registry.gd`, `scripts/battle/era_environment_director.gd`, `scripts/battle_table_3d.gd`
- **Updated comic assets & imports:** `assets/story/comics/COMIC_GLOBAL_OPENING/p{2,3,4,5}_*.png`, `anim_layers/p4_ink_spark_0..4.png`, `anim_layers/p5_ink_arc_0..4.png`, `p5_L2_fg.png`, and mipmap/high-quality flags on `p1..p8` `L0_bg`/`composite` `.import` files.
- **Docs & reports:** `TO-DO-LIST.md`, `docs/reports/PHASE5_PERFORMANCE_AND_VISUAL_QUALITY_REPORT.md`, `docs/reports/phase5_screenshots/*.png`, `reports/phase5_perf/*.json`.

---

## 12. Tests Performed and Their Results

| Suite | Mode | Result |
|---|---|---|
| `python tools/verify_i18n.py --require-all-10` | CLI | **PASS** (`0` errors, 10/10 locales, 3,849 EN keys, 100% glyph coverage) |
| `tools/verify_ci_headless.gd` | Headless | **PASS** (18 core scripts compiled) |
| `tools/verify_global_opening_cinema.gd` | Headless | **PASS** (`90/90`, `0` failed) |
| `tools/verify_phase4_2_acceptance.gd` | Headless | **PASS** (`27/27`, `0` failed; all 8 opening comic panels verified pure B&W) |
| `tools/verify_egypt_rome_campaigns.gd` | Headless | **PASS** (`229/229`, `0` failed) |
| `tools/verify_phase2_gameplay.gd` | Headless | **PASS** (`54/54`, `0` failed) |
| `tools/verify_phase5_battle_arenas.gd` | Headless | **PASS** (`26/26`, `0` failed; fallback, caching, light budget `<= 8`, hearth hidden) |
| `tools/verify_loading_and_performance_matrix.gd` | Headless | **19/20 PASS** *(1 pre-existing failure: `Globe must evaluate 4 campaign routes`)* |
| `tools/capture_phase5_visuals.gd` | OpenGL 3.3 `1920×1080` | **PASS** (`12/12` PNGs captured, visually inspected via `read_file`) |
| `tools/profile_phase5_baseline.gd` (×4 presets) | OpenGL 3.3 `1920×1080` | **PASS** (`high`, `low`, `medium`, `ultra`, `0` orphans) |

---

## 13. Exported Build Location and Build Identity

- **Export Preset:** `Windows Desktop` (`GL Compatibility`, `OpenGL 3.3`)
- **Output Path:** `D:\downpour-godot\build\windows\v0.5.0\LIALO.exe`
- **Byte Size:** `1,013,873,704` bytes (`~966.9 MiB`)
- **SHA-256:** `49F4A2939019AB0EFD9B49EC15A442B6038F5C4ED702BB0578BF4480DEAEB994`
- **Embedded Build Banner:** `LIALO BUILD | a8dae19 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY | DEV_UNLOCK`
- **Isolated 12s Live OpenGL 3.3 Smoke Test** (`LIALO_TEST_PROFILE_DIR` isolated, `--rendering-driver opengl3 --dev-unlock-campaigns`):
  - `HasExited`: `False`
  - `Responding`: `True`
  - `WorkingSet64`: **`355.4 MB`** *(~220 MB lighter than `v0.4.3.1` ~575 MB baseline)*
  - `STDERR_LINES`: **`0`**
  - Dev unlock verified: `[LIALO DEV_UNLOCK] active=true source=cmdline:--dev-unlock-campaigns`
  - Auto graphics preset verified: `LIALO GraphicsQuality auto-selected preset: high (gpu=NVIDIA GeForce RTX 4060)`
- **Legacy Builds Preserved Untouched:** `v0.4.0`, `v0.4.1`, `v0.4.2`, `v0.4.3`, and `v0.4.3.1` EXEs verified present and unmodified.

---

## 14. Remaining Problems and Incomplete Tasks

- **Pre-existing non-Phase-5 test failure:** `verify_loading_and_performance_matrix.gd` Scenario globe route check (`Globe must evaluate 4 campaign routes`, unchanged by this task).
- **Pre-existing shutdown leak warning:** `WARNING: 9 ObjectDB instances were leaked at exit` in full profiler runs (`2` in arena test, `0` orphan nodes). Tracked under `P5-32`.
- **Unverified hardware targets:** Low-end integrated (`Intel UHD / Vega`) and mid-range (`GTX 1060 / 1660`) GPUs are **not yet measured on real hardware**; current benchmark numbers are strictly RTX 4060 OpenGL 3.3.
- **Not tested in this turn:** Human foreground playtest with speakers/mouse across all 5 eras; remote WAN multiplayer; remaining unchecked P1/P2/P3 backlog tasks (`P5-10`–`P5-15`, `P5-17`–`P5-19`, `P5-21`–`P5-28`, `P5-31`, `P5-32`).
- **GitHub push:** Intentionally **NOT pushed** per explicit user instruction. Local commits only; `graphify-out/` preserved untouched.
