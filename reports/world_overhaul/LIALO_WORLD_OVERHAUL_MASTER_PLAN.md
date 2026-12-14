# LIALO — World, 3D Globe, Regional Environments & Campaign Overhaul Master Plan

**Status:** Planning Complete — Ready for Phase 1 Execution  
**Baseline Branch:** `feat/post-merge-milestone-v051` (`1f4bbdc`)  
**Planning Branch:** `planning/world-globe-overhaul`  
**Target Engine / Renderer:** Godot `4.7.2.stable` · `GL Compatibility` (`OpenGL 3.3`) · `1366×768` & `1920×1080`

---

## A. CURRENT PROJECT STATE (VERIFIED CODEBASE AUDIT)

### 1. Git & Branch Baseline
- **`feat/post-merge-milestone-v051`** (`1f4bbdc`): Verified v0.5.3 baseline (clean HUD, 6-zone battle table, `codex_open_spread.png`, `world_chronicle_map_2d.png`, 29/29 `verify_v053_playtest_overhaul.gd`, 695/695 `verify_campaign_encounters.gd`).
- **`main`** (`600325c`): Strictly preserved; no commits or merges made to `main`.

### 2. Existing World, Map & Streaming Systems
| System | Script / Asset | Current Implementation | Gap vs. Overhaul Vision |
|---|---|---|---|
| **Global Map** | `scripts/ui/global_campaign_atlas_2d.gd` | Strictly 2D `Control` rendering `world_chronicle_map_2d.png`, 5 flat era pins, Bezier route, compact `AtlasEraDossier`. | Flat 2D parchment map; no 3D spherical Earth, atmospheric rim, animated cloud altitude layer, or orbital-to-ground travel. |
| **Regional Map (4 Eras)** | `scripts/ui/regional_map_25d.gd` + `scripts/ui/regional_env_diorama_25d.gd` | `SubViewportContainer` (`114×78` sculpted terrain, `campaign_terrain_3d.gdshader`, `MeshBatchHelper`, MSAA 4x, 22 mapped GLBs from `assets/models/env_kits/`). | Terrain relief & settlement clusters are still relatively sparse; HUD & trail UI are duplicated separately inside `RegionalMap25D`; no weather/cloud reveal transition. |
| **Pirate Map (Era IV)** | `scripts/ui/pirate_ocean_map_3d.gd` | Separate 1,658-line `SubViewportContainer` (`pirate_ocean_water.gdshader`, 10 vessel/fort `NODE_POSITIONS`, duplicated HUD & nav dock). | Architecturally disconnected from `RegionalMap25D` / `RegionalEnvDiorama25D` and duplicates top bar, zoom dock, contracts drawer, and info panel. |
| **50 Encounters** | `scripts/campaign/campaign_encounter_atlas.gd` | Canonical `5` eras × `10` encounters (`ANT_01_ABU_SIMBEL`..`PRO_10_*`), `17` `EncounterRulesEngine` modifiers, `map_uv`, `env_preset`, `legacy_stage_idx`. | Fully intact & deterministic (695/695 checks); must remain 100% preserved via data-driven `EncounterLocation3D` adapters. |
| **Resource Streaming** | `scripts/core/resource_streamer.gd` | 31-line static helper calling `Toon.evict_textures_by_prefix(...)` and `capture_memory_snapshot()`. | Zero `ResourceLoader.load_threaded_request()`, zero tiered cache/LRU budgeting, zero predictive preloading, zero loading progress telemetry. |
| **Campaign Routing** | `scripts/downpour_root.gd` (`_open_region_map`, `_enter_era_region_with_zoom`) | Hard-switches `ScreenState` from Global Atlas to `RegionalMap25D` or `PirateOceanMap3D` after a 0.55s `cam_3d` tween. | Instant screen cut without cloud dive, weather transition, or shared regional HUD. |
| **3D Env Kits & Shaders** | `assets/models/env_kits/*.glb` (25 kits) + `shaders/campaign_terrain_3d.gdshader`, `pirate_ocean_water.gdshader`, `ink_storm_cloud.gdshader` | Reusable Blender woodcut-textured kits (`egypt_*`, `rome_*`, `medieval_*`, `pirate_*`, `chicago_*`, trees, crags, mesas). | Ready to reuse & expand with multi-material variation, biome clustering, and LOD/instancing. |

### 3. Risks & Compatibility Constraints
1. **50-Encounter & SaveStore v3 Preservation:** Every `encounter_idx (0..9)`, `id`, `legacy_stage_idx (0..3)`, reward, and `SaveStore` v3 key MUST stay backward-compatible.
2. **OpenGL 3.3 (`GL Compatibility`) Budget:** No Vulkan-only features (`FogVolume`, compute shaders, SDFGI). Keep active per-mesh lights `<= 7`, batch static props with `MeshBatchHelper` / `MultiMeshInstance3D`, and avoid `frame_post_draw` awaits under `--headless`.
3. **10-Locale & Reduced Motion Compliance:** All new HUD/globe/loading strings must route through `LialoI18n` across `cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`, and `UiMotion.is_reduced_motion()` must skip/shorten orbital travel & cloud swirls cleanly.

---

## B. TARGET ARCHITECTURE

```text
CampaignWorldSystem (Coordinator mounted in DownpourRoot)
├── GlobalWorldGlobe3D (Control + SubViewportContainer, OpenGL 3.3)
│   ├── EarthRenderer (Procedural/textured stylized sphere, bathymetry, normal relief, day/sun light)
│   ├── GlobeAtmosphere (Fresnel atmospheric rim shader, stylized scattering)
│   ├── CloudLayer (Separate rotating cloud shell + soft projected cloud shadow pass)
│   ├── GeographicLocator (Lat/Lon -> unit-sphere 3D Vector3 & tangent basis, extensible registry)
│   └── CampaignDestinationManager (5 Era pins + future-ready slots, unlock/cleared/hover states)
│
├── GlobeTravelTransition (Reusable state machine + camera/weather orchestrator)
│   ├── CameraTravelController (Orbital align -> zoom dive -> oblique 3D regional settle)
│   ├── AtmosphericTransition (Altitude-driven rim & FOV curve)
│   ├── WeatherTransition (Era-tuned dust/mist/clouds/rain reveal)
│   └── TransitionStateManager (Preload sync, cancel/recovery, Reduced Motion bypass, loading fallback)
│
├── WorldResourceManager (Tiered cache & threaded loader extending ResourceStreamer)
│   ├── RegionResourceCache (Tier 1 Essential, Tier 2 Active Region, Tier 3 Encounter, Tier 4 LRU Warm)
│   ├── PredictivePreloader (Globe open -> load Tier 1; Era hover/select -> threaded Tier 2+3 load)
│   ├── MemoryBudgetManager (Ref-counted assets + configurable VRAM/RAM ceiling + LRU eviction)
│   └── LoadingProgressTracker (Real `ResourceLoader.load_threaded_get_status` progress UI)
│
├── RegionalWorldSystem3D (Unified 3D world shell hosting RegionalEnvDiorama25D & PirateOceanMap3D)
│   ├── RegionLoader & RegionalTerrain (Multi-biome heightfields, Nile/rivers/coastlines, distant landmarks)
│   ├── RegionEnvironmentBuilder (25+ Blender kits instanced via MultiMesh/batching, biome clusters)
│   ├── RegionWeatherController (Sand haze, Mediterranean sun, European mist/rain, tropical squall, 1920s night rain)
│   └── EncounterLocationManager -> 10x EncounterLocation3D per era (50 total, data-driven from CampaignEncounterAtlas)
│
├── CampaignHudCommon (Shared, localized 1366×768 & 1920×1080 HUD overlay)
│   └── Region title, era/date, compass, zoom/pan dock, encounter card, progress, Back-to-Globe, Contracts, Codex
│
└── CampaignNarrativeDirector
    ├── NarrativeContinuity (5-era connected arc across lore, characters & Seal progression)
    ├── CodexIntegration (Optional archive synced with discoveries)
    └── ComicChapterBridge (Integrated narrative chapter presentation)
```

### Geographic Coordinate Mapping (Extensible `GeographicLocator`)
Coordinates map `(lat_deg, lon_deg)` to sphere normal `(cos(lat)*cos(lon), sin(lat), cos(lat)*sin(lon))`:
- `antika` (Ancient Egypt & Greece): `26.8° N, 30.8° E` (Nile Valley / Luxor–Giza)
- `rim` (Roman Empire): `41.9° N, 12.5° E` (Rome / Italian Peninsula)
- `stredovek` (Medieval Europe & Bohemia): `50.1° N, 14.4° E` (Prague / Central Europe)
- `objavy` (Age of Piracy & Caribbean): `18.5° N, 72.3° W` (Caribbean Sea / Tortuga–Port Royal)
- `prohibicia` (Prohibition America): `41.9° N, 87.6° W` (Chicago / Great Lakes)
- *Future-ready:* Registry dictionary accepts new regions (e.g. `russia`: `55.8° N, 37.6° E`) via config only.

---

## C. IMPLEMENTATION ROADMAP (PHASES 0–8)

| Phase | Scope & Key Deliverables | Dependencies | Complexity | Key Acceptance Criteria |
|---|---|---|---|---|
| **Phase 0** | Code/asset/save/narrative audit + Master Plan, Status & QA docs (`reports/world_overhaul/*`). | None | S | Baseline verified; zero production regressions. |
| **Phase 1** | `GlobalWorldGlobe3D`: stylized 3D Earth sphere, continents/oceans, atmospheric rim shader, animated cloud shell, `GeographicLocator`, mouse drag/zoom + controller/keyboard nav, 5 era pins + lock/clear states, wired behind feature flag or `DownpourRoot` World entry. | Phase 0 | L | Globe renders at 60 FPS on OpenGL 3.3; all 5 pins map to true lat/lon; selection & lock states match `LialoCatalog`. |
| **Phase 2** | `GlobeTravelTransition`: orbital align -> camera dive -> altitude cloud pass -> era-specific weather reveal -> settle on region; safe cancel/recovery; `UiMotion.is_reduced_motion()` fast-path; fallback loading UX. | Phase 1, Phase 3 | M | Smooth transition without frame spikes `> 33ms`; cancel restores valid state; Reduced Motion skips camera dive cleanly. |
| **Phase 3** | `WorldResourceManager`: threaded preloading (`ResourceLoader.load_threaded_request`), 4-tier LRU cache with memory cap, real progress bar, hit/miss & VRAM telemetry, backward-compatible `ResourceStreamer` facade. | Phase 0 | M | Return visits hit Tier 4 cache (>50% faster load); zero unbounded memory growth across 5 region switches. |
| **Phase 4** | **Ancient Egypt Vertical Slice:** Rich Nile valley, dunes, sandstone ridges, oases, varied palms, pyramids/temples/villages/camps, trade roads, warm dusty atmosphere, 10 distinct `EncounterLocation3D` vignettes (`ANT_01..10`). | Phases 1–3 | XL | Top-down oblique readability benchmark approved via dual-res OpenGL screenshots; all 10 Egyptian encounters launchable. |
| **Phase 5** | **Remaining 4 Regions:** Roman Empire (aqueducts, villas, Colosseum, cypress, hills), Medieval Europe (castles, rivers, bridges, forests, mines), Age of Piracy (unified `PirateOceanMap3D` integration + islands/ports/ships), Prohibition America (1920s Chicago urban grid, rail bridges, docks, speakeasies, night lights). | Phase 4 | XL | All 50 encounters (`5 × 10`) have distinct terrain/landmark vignettes and pass `verify_campaign_encounters.gd`. |
| **Phase 6** | `CampaignHudCommon`: Extract duplicated top bar, zoom/pan dock, encounter panel, contracts & back-to-globe navigation from `RegionalMap25D` & `PirateOceanMap3D` into one responsive localized HUD. | Phases 4–5 | M | Zero UI overlap at `1366×768` & `1920×1080`; `verify_i18n.py --require-all-10` passes 100%. |
| **Phase 7** | `CampaignNarrativeDirector`: Narrative continuity map across all 5 eras, environmental storytelling hooks, Codex archive sync, and 1 validated redesigned comic chapter pilot before bulk conversion. | Phases 5–6 | L | End-to-end story arc legible in-world without Codex dependency; 1 comic chapter validated visually. |
| **Phase 8** | Full World QA & Optimization: 50-encounter + 5-transition soak, cold vs. cached profiling, SaveStore v3 compatibility, dual-res OpenGL 3.3 visual capture matrix, final report. | Phases 1–7 | L | 0 test failures, >= 60 FPS target on RTX 4060 at 1080p, all 12+ visual QA shots inspected. |

---

## D. PHASE 1 IMMEDIATE VERTICAL SLICE SPECIFICATION (NEXT EXECUTION TARGET)

When implementation begins on Phase 1:
1. Create `scripts/world/geographic_locator.gd` (pure math `lat_lon_to_vec3` + extensible `REGION_GEO_SPECS`).
2. Create `shaders/globe_earth.gdshader` & `shaders/globe_atmosphere.gdshader` (OpenGL 3.3 `GL Compatibility` safe: continent/ocean relief, specular ocean sheen, Fresnel rim, animated dual-layer cloud shell).
3. Create `scripts/ui/global_world_globe_3d.gd` exposing the exact compatibility signals (`era_selected`, `era_enter_requested`, `back_to_lobby_requested`, `deck_requested`, `shop_requested`, `codex_requested`) and methods (`open_atlas`, `select_era`, `get_selected_era_id`) so `DownpourRoot` integrates seamlessly while preserving fallback tests.
4. Validate via dedicated `tools/verify_world_globe_3d.gd` + OpenGL 3.3 screenshot inspection at `1366×768` & `1920×1080`.
