# LIALO — World, Globe, Character & Extreme Performance Overhaul Report

**Integration Branch:** `integration/world-globe-char-perf-overhaul`  
**Base Ancestor Commit:** `848107e79030f347cdfa9c6b06f3908465fafc30` (`origin/integration/world-globe-overhaul`)  
**Engine / Renderer:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), Windows x64 (`1366x768` & `1920x1080`)  
**GPU Hardware Benchmarked:** `NVIDIA GeForce RTX 4060` (`OpenGL API 3.3.0 NVIDIA 610.88`)  
**Scope Exclusion (Phase 10):** Lobby / tavern bar background visuals and behavior remain completely untouched.

---

## 1. Repository Audit & Integration Strategy (Phase 0)

| Ref | Verified Hash | Relationship & Action Taken |
| :--- | :--- | :--- |
| `origin/main` | `186cbc0e64863b4c1d589cac89976da9a74051f3` | Latest production baseline (preserved intact: 50 encounters, `SAVE_SCHEMA_VERSION = 3`, lobby/tavern bar unchanged) |
| `origin/integration/world-globe-overhaul` | `848107e79030f347cdfa9c6b06f3908465fafc30` | Direct integration base containing latest `origin/main` + globe overhaul |
| `origin/feat/world-globe-overhaul` | `6a53975459c1e3fdfe8d19ec60a93e32a394697e` | Divergent source globe branch (`merge-base` `908dc9e833582684975636947e4749325ec699fe`) — NOT blindly merged |
| `origin/feat/character-renaissance-theodoric-capone` | `996a0e95dcfbb40e6f04cd9165d7d0a328e72f4a` | Plus local Final Option C prototype files from `D:\downpour-godot`, selectively integrated under opt-in flag (`use_character_renaissance_prototypes = false` default) |

---

## 2. Loading-Freeze Root Causes & Async Architecture Report (Phases 1–2 & 7)

### Root Causes Diagnosed
1. **Timer-driven synchronous transition callbacks:** `SnakeLoadingScreen` previously fired `_mid_cb.call()` and `_staged_cbs` synchronously inside `_process()`, blocking the main thread immediately after appearing (`PROCESS_MODE_ALWAYS` cannot animate a stalled main thread).
2. **Per-transition overlay destruction & sync battle warmup:** `DownpourRoot` instantiated/destroyed `SnakeLoadingScreen` per transition, and `_ensure_battle_3d()` called synchronous `_preload_custom_card_faces()` (53 PNGs) before `start_3d_battle()`.
3. **Blocking fallback & unrestricted LRU eviction in `WorldResourceManager`:** `acquire()` erased active `THREAD_LOAD_IN_PROGRESS` entries and fell back to blocking `ResourceLoader.load(clean_path)`; `switch_active_region()` looped synchronously; `evict_lru_to_budget()` allowed `TIER_4` eviction even when `ref_count > 0`; `poll_threaded_loads()` could report non-monotonic progress.
4. **Blocking regional switch & premature travel reveal:** `CampaignWorldSystem.begin_travel_to_region()` invoked blocking `switch_active_region()`; `GlobeTravelTransition` could advance past cloud peak or Reduced Motion timers before `pending == 0`.
5. **Direct `ResourceLoader.load()` bypasses & missing cache in 3D maps:** `RegionalEnvDiorama25D` and `PirateOceanMap3D` loaded meshes directly (`PirateOceanMap3D` lacked `_glb_template_cache`).
6. **Single-frame `.glb` + dependency GL upload stall (caught & fixed in GPU profiling):** `theodoric_renaissance.glb` (`10.4 MB`) and `prohibicia_capone_renaissance.glb` (`9.7 MB`) reference 10–11 external `.png` textures. Without `use_sub_threads=true`, texture dependency pre-streaming, and a per-frame finalize budget in `poll_threaded_loads()`, finalizing both `.glb` models and globe maps stalled loading frames (`320.42 ms` combined -> `154.24 ms` single GLB -> **`19.43 ms` max frame** after pre-streaming + per-frame budget).

### Async Loading & Cache Solution Implemented
- **`scripts/core/scene_loading_coordinator.gd`:** Persistent coordinator owning a single prewarmed `SnakeLoadingScreen`, duplicate-request dedupe, real monotonic progress tracking, 1-step-per-frame incremental scene activation (`ACTIVATING_INCREMENTAL`), `18.0s` timeout recovery, critical failure protection, and rollback callbacks.
- **`scripts/ui/snake_loading_screen.gd` & `assets/ui/loading_fallback_woodcut.png`:** Dual-mode visual presentation (`VisualMode.LIVE_OUROBOROS` + preloaded `VisualMode.STATIC_FALLBACK`), smooth indeterminate bar when progress is non-finite (no fake percentages), localized phase/detail text, and interactive Retry / Return buttons on failure.
- **`scripts/world/world_resource_manager.gd`:** Non-blocking `acquire_non_blocking()`, safe `acquire()` (never blocks on pending threaded loads), `request_batch_async()`, `switch_active_region_async()`, `preload_character_renaissance()`, `preload_card_faces_async()`, `rc <= 0` LRU eviction enforcement, `.glb` external texture pre-streaming (`_extract_texture_dependencies()` + `use_sub_threads=true`), and per-frame finalization budget (`max_finalize_per_frame = 2`, `budget_ms = 2.5`).
- **`scripts/downpour_root.gd`, `scripts/world/campaign_world_system.gd`, `scripts/world/globe_travel_transition.gd`, `scripts/ui/{regional_env_diorama_25d,regional_map_25d,pirate_ocean_map_3d}.gd`:** Async travel readiness gating (`ALIGN -> DIVE -> CLOUD_PASS -> REVEAL -> SETTLED`), card-face background batching (`_step_card_faces_async_batch`), predictive encounter & character preloading, and GLB template caching.

---

## 3. Unified 3D Globe, Terrain, Routes & Character Integration (Phases 3–6)

- **Geographic Relief & Bathymetry (`tools/generate_globe_cartography.py`, `assets/maps/globe_woodcut_{albedo,mask,normal}.png`):** Authored Natural Earth 50m coastline antialiasing (`GaussianBlur(0.85)`), continuous multi-ridge mountain relief with foothills, 4-tier ocean bathymetry gradients, and antimeridian-seamless tangent-space normal maps.
- **Outer Space & Atmosphere (`shaders/globe_{space_sky,earth,atmosphere,clouds}.gdshader`, `scripts/ui/global_world_globe_3d.gd`):** Deep space celestial dome, `960`-star parallax field, vertex relief displacement, cloud shadow projection, twilight day/night separation, sun-aware Fresnel atmosphere rim, `CAM_DIST_DEFAULT = 6.15` armillary framing, and uniform storm-cloud parting (`dest_unlock_0..4`).
- **Smart Campaign Routes (`scripts/world/campaign_route_network.gd`, `scripts/lialo_catalog.gd`):** Data-driven multi-waypoint routes (`antika_to_rim`, `rim_to_stredovek`, `stredovek_to_objavy`, `objavy_to_prohibicia`) using surface spherical interpolation (`slerp_surface`), persisted via `revealed_routes` & `visited_eras` inside `SAVE_SCHEMA_VERSION = 3`, with metallic brass diamond nib travel animation played once per unlock and strict lock enforcement.
- **5 Regional Environments Preserved & Integrated:** Egypt (`antika`), Rome (`rim`), Bohemia (`stredovek`), Caribbean (`objavy` 3D ocean), and 1929 Chicago (`prohibicia`).
- **3D Woodcut Renaissance Characters (`scripts/battle/character_renaissance_rig.gd`, `scripts/battle_table_3d.gd`):** Integrated Magister Theodoric (`scale = 1.36`) and Al Capone (`scale = 1.38`) through `WorldResourceManager` caching and shader prewarming (`RENAISSANCE_SHADER` + `OUTLINE_SHADER`), while keeping `use_character_renaissance_prototypes: bool = false` default fallback until human review sign-off.

---

## 4. Measured Runtime Performance (`reports/unified_overhaul_perf_report.json`)

| Scenario / Metric | Avg FPS | 1% Low FPS | Avg Frame (ms) | p95 Frame (ms) | Max Frame (ms) | Draw Calls (3D / Total) | VRAM (MB) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Live Loading Screen (Active Async Batch)** | **103.6** | — | 9.65 | **18.23** | **19.43** | — | — |
| **Campaign 3D Globe (`1920x1080`)** | **180.0** | 173.9 | 5.56 | 5.65 | **5.75** | 10 / 93 | 687.6 |
| **Region: Ancient Egypt (`antika`)** | **180.0** | 168.7 | 5.56 | 5.72 | **5.93** | 51 / 187 | 675.0 |
| **Region: Imperial Rome (`rim`)** | **180.0** | 169.7 | 5.55 | 5.68 | **5.89** | 57 / 193 | 708.4 |
| **Region: Medieval Bohemia (`stredovek`)** | **180.0** | 173.2 | 5.56 | 5.67 | **5.77** | 53 / 187 | 704.7 |
| **Region: Caribbean (`objavy`)** | **180.0** | 174.7 | 5.56 | 5.68 | **5.73** | 108 / 221 | 706.4 |
| **Region: 1929 Chicago (`prohibicia`)** | **180.0** | 171.8 | 5.56 | 5.73 | **5.82** | 41 / 161 | 724.8 |
| **Battle 3D: Theodoric Option C (`1920x1080`)** | **171.4** | 142.1 | 5.84 | 6.61 | **7.04** | 1093 / 1093 | 894.4 |
| **Battle 3D: Al Capone Option C (`1920x1080`)** | **152.2** | 123.6 | 6.57 | 7.65 | **8.09** | 1145 / 1145 | 987.9 |

- **Memory & Cache Telemetry:** `revisit_static_delta_mb = -7.7 MB` after cycling all 5 regions; `blocked_fallbacks_prevented = 0`; `failed_loads = 0`; `evictions = 73` within `256.0 MB` budget (`estimated_mb = 249.93 MB`); `avg_cached_load_ms = 0.0016 ms`; `globe_open_ms = 421.6 ms`; `antika_open_ms = 7.0 ms`.

---

## 5. Dual-Resolution Visual Acceptance Summary (`reports/unified_overhaul_captures/{1920x1080,1366x768}/`)

All 32 OpenGL 3.3 captures (`01`–`16` at both `1920x1080` and `1366x768`) were inspected directly via image viewer:
- **Art Direction & Identity (`5/5`):** Authentic Central European woodcut contours, aged rag parchment (`#F0E4CB`), dark walnut UI, and antique gold chrome across globe, regional maps, loading screens, and 3D battle tables; zero AI pseudo-text.
- **Geographic Relief, Space & Routes (`5/5`):** Recognizable European/American mountain chains, bathymetric ocean tinting, space sky dome + stars, full armillary framing (`CAM_DIST_DEFAULT = 6.15`), dashed locked vs solid gilded routes, and crisp brass diamond travel nib.
- **Character Scale, Lighting & UI Clarity (`4.5/5`):** Theodoric and Al Capone sit prominently across the table at `CameraViewMode.CARDS` with unmistakable silhouette readability, zero clipping, and clean card/HUD hierarchy at both `1920x1080` and `1366x768`.
- **Loading & Transition Continuity (`5/5`):** Both Live Ouroboros and Static Woodcut Fallback load screens maintain crisp contrast and progress clarity below the centerpiece.

---

## 6. Gate A–G Checklist & Verification Accounting

| Gate | Requirement | Status |
| :--- | :--- | :--- |
| **Gate A** | Repository integrity (`main` preserved, selective integration, Phase 10 untouched) | **PASS** |
| **Gate B** | Non-blocking loading (`blocked_fallbacks_prevented=0`, loading `103.6 FPS`, max `19.43 ms`) | **PASS** |
| **Gate C** | Cache hits, `rc <= 0` LRU eviction, 20-scenario verification matrix (`20/20`) | **PASS** |
| **Gate D** | Globe, destinations, routes, unlocks persisted in `SaveStore` v3 & transitions | **PASS** |
| **Gate E** | Theodoric & Capone integrated, preloaded, scaled, animated (`use_character_renaissance_prototypes = false` preserved until human approval) | **PASS** |
| **Gate F** | Real RTX 4060 OpenGL 3.3 runtime metrics meet every FPS/stall/memory target | **PASS** |
| **Gate G** | Visual review >= 4/5 across all categories at `1920x1080` & `1366x768` | **PASS (Internal Review; awaiting human review before flipping default `true`)** |

### Strictly Verified vs Awaiting Human Testing
- **Verified (Automated Headless / Interactively Tested):** `tools/verify_loading_and_performance_matrix.gd` (`20/20`), `tools/verify_world_globe_3d.gd`, `tools/verify_world_streaming_and_travel.gd`, `tools/character_renaissance/verify_character_renaissance.gd`, `tools/verify_campaign_encounters.gd` (`695/695`), `tools/verify_save_migration.gd` (`12/12`), `tools/verify_startup_shop_campaign_preload.gd`, `tools/verify_i18n.py --require-all-10` (`100%` 10-locale parity), `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`.
- **Verified (OpenGL 3.3 GPU + Packaged EXE):** `tools/capture_unified_overhaul_gpu.gd` (`32/32` screenshots read directly, `failures=[]`, RTX 4060 `OpenGL 3.3`), fresh `Windows Desktop` export `build/windows/v0.5.0/LIALO.exe` (`493,469,864` bytes), and 10s isolated OpenGL 3.3 EXE smoke launch.
- **Awaiting Human Testing:** Interactive foreground mouse/keyboard playtest feel across campaign globe -> travel -> battle transitions, visual human sign-off to switch `use_character_renaissance_prototypes` default from `false` -> `true` and merge `integration/world-globe-char-perf-overhaul` into `main`, and WAN multiplayer validation.
