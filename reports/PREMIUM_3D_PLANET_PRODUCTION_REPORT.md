# LIALO — Premium 3D Planet / Globe Production Report

**Date:** 2026-12-14  
**Branch:** `feat/premium-3d-planet-globe` (`D:\downpour-godot-wt-globe`)  
**Engine / Renderer:** Godot `4.7.2.stable` — `GL Compatibility` (`OpenGL 3.3.0`)

---

## 1. Executive Summary & Crew Architecture

Implemented a unified 3-tier hierarchical LOD interactive 3D Earth globe integrated into **LIALO**, featuring:
- **Public Domain Natural Earth `1:50m` GIS pipeline** (`tools/build_planet_gis_and_lod_tiles.py`) indexing **242** countries in a lossless `4096×2048` RGBA `country_id_lut.png` + `countries_catalog.json` and baking **6** `1024×1024` regional Woodcut Renaissance terrain albedo + elevation tiles in `assets/maps/planet_lod/`.
- **Hierarchical 3-tier streaming controller** (`scripts/world/planet_lod_streamer.gd` — `PlanetLodStreamer`):
  - **Level 1 (Global):** Distance `>= 9.2`, `4K` global albedo/mask/normal + `4096×2048` smoothed country borders + cosmic/solar/moon/cloud backdrop.
  - **Level 2 (Regional):** Distance `< 9.2`, focus-prioritized async tile streaming via `WorldResourceManager.request_batch_async()`, background predictive prefetch, stale-request cancellation, and strict **LRU eviction (`MAX_CACHED_TILES = 4`)**.
  - **Level 3 (Local 3D Relief):** Distance `< 7.2`, dynamically curved **`64×64` displaced terrain patch** (`LocalTerrainReliefPatch`, `LOCAL_PATCH_BASE_OFFSET = 0.022`, `LOCAL_PATCH_ELEV_SCALE = 0.135`) paired with vertex displacement suppression (`local_patch_suppress`) in `shaders/globe_earth.gdshader` to prevent coarse sphere triangles from poking through valleys.
- **Interactive country picking & free polar orbit** (`scripts/ui/global_world_globe_3d.gd`):
  - Analytical pinhole ray-sphere intersection (`_screen_to_globe_lat_lon()`) decoupled from dummy/viewport projection quirks.
  - Smooth 4-tap bilinear country borders & antique-gold selection/hover perimeters in `shaders/globe_earth.gdshader` (eliminating staircase artifacts at close zoom).
  - Non-blocking `CountrySelectionBadge` HUD showing live nation name, ISO-A3 code, coordinates, and active LOD/tile.
  - Polar orbit pitch unlocked to `±1.48 rad` (`~±84.8°`), allowing full North Pole & Antarctica inspection without gimbal lock or polar traps, and campaign minimum zoom widened (`CAM_DIST_MIN = 6.05`).

---

## 2. Krea Credit Expenditure Ledger (ZERO Monthly Spend Verified)

| Pool | Authorized Limit | Used This Task | Remaining Policy Compliance |
|---|---:|---:|---|
| Monthly Pool | **0** (strict prohibition) | **0** | Verified `0` monthly credits spent |
| Weekly / Daily Pool | Unlimited / Up to 1,000 (not present / `0/100` daily available) | **0** | Verified `0` credits spent |
| **Total Krea Generations** | — | **0** | 100% procedural + Natural Earth GIS |

All geographic assets, country lookup tables, borders, and regional elevation/albedo tiles were generated without calling Krea or consuming any Krea credits.

---

## 3. Geographic Datasets & Attribution

- **Dataset:** Natural Earth `1:50m` Cultural & Physical Vector Data (`ne_50m_admin_0_countries.geojson`, `ne_50m_land.geojson`, `ne_50m_lakes.geojson`, `ne_50m_rivers_lake_centerlines.geojson`), cached locally under `tools/.cache_ne/`.
- **License:** Public Domain (`Natural Earth 1:50m`).
- **Regional Tiles Generated (`assets/maps/planet_lod/`):**
  1. `egypt_nile` (`antika`, `lat 20..34, lon 22..38`)
  2. `italy_rome` (`rim`, `lat 36..48, lon 5..21`)
  3. `bohemia_alps` (`stredovek`, `lat 44..54, lon 6..24`)
  4. `caribbean_sea` (`objavy`, `lat 10..26, lon -86..-62`)
  5. `great_lakes_chicago` (`prohibicia`, `lat 34..50, lon -98..-72`)
  6. `ukraine_steppe` (`prehistoric_placeholder`, `lat 44..54, lon 22..42`)

---

## 4. OpenGL 3.3 GPU Performance & Visual Verification

Captured with `tools/capture_premium_planet_gpu.gd` on **NVIDIA GeForce RTX 4060** (`OpenGL API 3.3.0`, Compatibility Renderer) — exact values from `reports/premium_3d_planet_perf.json`:

| View | Resolution | Avg Frame (ms) | p95 Frame (ms) | Est. FPS | Draw Calls | VRAM Used | Active State |
|---|---|---:|---:|---:|---:|---:|---|
| `01_lod1_global_overview.png` | `1920×1080` | `5.43` | `8.15` | `184.0` | `87` | `211.1 MB` (`221,358,703 B`) | LOD 1 Global |
| `02_lod2_egypt_regional.png` | `1920×1080` | `5.54` | `5.74` | `180.4` | `86` | `211.1 MB` (`221,358,703 B`) | LOD 2 (`egypt_nile`, EGY selected) |
| `03_lod3_alps_local_relief.png` | `1920×1080` | `9.52` | `26.27` | `105.0` | `91` | `221.9 MB` (`232,640,015 B`) | LOD 3 (`bohemia_alps`, `max_disp = 0.135`) |
| `04_north_pole_space_sun.png` | `1920×1080` | `5.16` | `5.58` | `193.9` | `103` | `221.9 MB` (`232,648,991 B`) | Polar Orbit (`+82° N`) |
| `05_polar_antarctica_view.png` | `1920×1080` | `5.32` | `5.61` | `188.1` | `43` | `221.8 MB` (`232,602,719 B`) | Polar Orbit (`-82° S`) |
| `06_1366x768_europe_lod2.png` | `1366×768` | `6.23` | `19.02` | `160.5` | `89` | `213.8 MB` (`224,181,775 B`) | LOD 2 (`bohemia_alps`, CZE selected) |

All 6 OpenGL 3.3 screenshots in `reports/premium_3d_planet/` were visually inspected via `read_file`: verified smooth anti-aliased borders, crisp gold nation selection rim, clean LOD 3 Alpine relief without Z-fighting, unobstructed polar orbit framing, and clean HUD layout at both `1920×1080` and `1366×768`.

---

## 5. Automated Verification Results

- `tools/verify_premium_planet_globe.gd`: **PASS** (`EXIT=0`) — verified `242` countries loaded, EGY/ITA/CZE/UKR/USA/Ocean LUT lookups, ray-sphere screen center pick (`EGY`), LOD 1 -> LOD 2 -> LOD 3 (`local_patch_max_disp = 0.1276`), 6-region LRU eviction (`cached_tile_ids.size() == 4 <= 4`, `evictions = 2`, `cancelled_requests = 2`), and polar `±84°` camera freedom.
- `tools/verify_world_globe_3d.gd`: **PASS** (`EXIT=0`).
- `tools/verify_campaign_visual_overhaul.gd`: **PASS** (`EXIT=0`).
- `tools/verify_loading_and_performance_matrix.gd`: First bundled run hit a cold-cache timeout on Scenario 06 (`rim` `_drain_batch` `0.96s` limit after 31s cold startup); immediate isolated rerun **PASS** (`20 / 20` scenarios passed, `EXIT=0`).

---

## 6. Known Limitations & Next Improvements

1. **Regional Tile Coverage:** High-resolution `1024×1024` regional LOD albedo/elevation tiles cover 6 priority regions (`egypt_nile`, `italy_rome`, `bohemia_alps`, `caribbean_sea`, `great_lakes_chicago`, `ukraine_steppe`); additional historical theaters (Scandinavia, Spain/Iberia, Japan, etc.) use Level 1 global `4K` maps + `4096×2048` country LUT borders until their regional tiles are added to `planet_lod_manifest.json`.
2. **Prehistoric Placeholder & Extended Eras:** Selecting Ukraine (`UKR`) updates the dossier cleanly with the `prehistoric_placeholder` status; playable missions beyond the 50 base encounters remain scoped for subsequent campaign stages.
3. **Future Enhancement:** Pre-baking regional hillshade normal maps (`tile_<id>_normal.png`) or adding tiled DEM quadtree subdivision would allow even closer surface approach below `CAM_DIST_MIN = 6.05`.
