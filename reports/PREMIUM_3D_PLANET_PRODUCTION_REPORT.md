# LIALO — Premium 3D Planet / Globe Production Report (Waves 1–5: True 3D Sculpted Planet, 25 Varied Diorama Kits, Dense Forests & Crisp Coastlines)

**Date:** 2026-12-15  
**Branch:** `feat/premium-3d-planet-globe` (`D:\downpour-godot-wt-globe`)  
**Engine / Renderer:** Godot `4.7.2.stable` — `GL Compatibility` (`OpenGL 3.3.0`)

---

## 1. Executive Summary & Wave 5 Upgrades

Transformed LIALO's 3D World Globe with full architectural/terrain variety, continuous dense 3D European & Nordic forests, razor-sharp Sweden/Baltic/European coastlines, and real-time OpenGL 3.3 cast shadows:

- **Wave 5 — 25 High-Detail Varied Blender 3D Models (`tools/blender_build_globe_diorama_kit.py` -> `assets/models/globe_diorama/*.glb`):**
  1. **6 Dense Multi-Tree Forest Groves (each 7–9 overlapping sculpted trees so Europe reads as continuous lush forest carpets):**
     - `globe_forest_broadleaf_dense_a.glb`, `globe_forest_broadleaf_dense_b.glb`, `globe_forest_conifer_alpine_a.glb`, `globe_forest_conifer_taiga_b.glb`, `globe_forest_mediterranean_grove.glb`, `globe_forest_palm_oasis.glb`.
     - **574** batched multi-tree groves (`~4,200+` physical trees) across Bohemia, Bavaria, Black Forest, Carpathians, Poland, France, Sweden/Norway/Finland taiga (`r >= 0.58` strict inland mask), Eurasia, Italy/Greece, Nile, Caribbean, Amazon & Great Lakes with per-grove foliage color tinting (`use_colors = true`).
  2. **5 Distinct Snow-Capped Mountain Formations (`MountainRock` + crisp `MountainSnowCap` surfaces):**
     - `globe_mtn_alpine_spire.glb`, `globe_mtn_ridge_massif.glb`, `globe_mtn_himalaya_horn.glb`, `globe_mtn_highland_crag.glb`, `globe_mtn_volcanic_peak.glb` (`165` formations across 11 global chains + Vesuvius, Etna, Kilimanjaro & Fuji).
  3. **4 Distinct Desert Formations (`74` strictly inland instances):**
     - `globe_desert_dune_crescent.glb`, `globe_desert_canyon_butte.glb`, `globe_desert_rock_arch.glb`, `globe_desert_oasis_palms.glb`.
  4. **2 Detailed Historical Maritime Vessels (`6` active ships):**
     - `globe_ship_caravel.glb` (3-masted Renaissance caravel with curved hull, raised castles & sails) and `globe_ship_galley.glb` (Mediterranean galley with bronze ram prow & oars).
  5. **8 New Hero European & World Landmarks (`30` total landmarks combining new & rebuilt kits):**
     - `globe_landmark_gothic_cathedral.glb`, `globe_landmark_walled_town.glb`, `globe_landmark_viking_stave.glb`, `globe_landmark_windmill_hamlet.glb`, `globe_landmark_renaissance_palace.glb`, `globe_landmark_acropolis.glb`, `globe_landmark_minaret_citadel.glb`, `globe_landmark_watchtower_fortress.glb`.
- **Sweden, Baltic & Europe Coastline Cleanup:**
  - `shaders/globe_earth.gdshader`: Added 4K pixel-exact SDF coastline cutout (`if (sdf < -0.0025) discard;`) and LOD 2 coastal shoreline smoothing (`smoothstep(0.42, 0.74, vm_blur.r)`), completely eliminating coarse triangle overhang artifacts across Sweden, Norway, Denmark, UK, and the Adriatic.
  - `scripts/world/planet_lod_streamer.gd`: Added `if (v_elev_norm < 0.003) discard;` and smooth `land_t` shoreline ramp so LOD 3 coastal bays remain clean.
  - `scripts/ui/global_world_globe_3d.gd`: Hidden unrevealed `RouteState.LOCKED` grey bars across Europe & North Sea (`_rebuild_chronology_arcs()`), with `began_surface` safety guard preventing empty `ImmediateMesh` errors.
  - `scripts/world/globe_surface_diorama_3d.gd`: Kept cloud clusters clear of primary campaign pins (`antika`, `rim`, `stredovek`) and aligned `_sample_terrain_altitude()` with `globe_earth.gdshader`.

---

## 2. Krea Credit Expenditure Ledger (Cap: <= 600 / Wave 4–5 <= 500)

| Wave | Assets | Source / Model | Starting Balance | Ending Balance | Monthly Credits Spent |
|---|---|---|---:|---:|---:|
| Waves 1–4 | 16 Planet/Prop/Relief Tiles (`00_krea_assets_used_sheet.png`) + 4 Blender Clouds | `Krea 3`, `Nano Banana 3` (`Unlimited`), Sobel/AO | `18,706` | `18,706` | `0` |
| Wave 5 | 25 Multi-Material Blender 3D Globe Diorama GLBs + Coastline SDF Cutout | Headless Blender 5.3 + Krea surface skinning | `18,706` | `18,706` | `0` |
| **Total** | **16 Tiles + 29 Sculpted Blender 3D Models** | — | **`18,706`** | **`18,706`** | **`0`** |

---

## 3. Geographic Datasets & Attribution

- **Dataset:** Natural Earth `1:50m` Cultural & Physical Vector Data (`ne_50m_admin_0_countries.geojson`, `ne_50m_land.geojson`, `ne_50m_lakes.geojson`, `ne_50m_rivers_lake_centerlines.geojson`), cached under `tools/.cache_ne/`.
- **License:** Public Domain (`Natural Earth 1:50m`).

---

## 4. OpenGL 3.3 GPU Performance & Visual Verification (Wave 5 Final)

Captured with `tools/capture_premium_planet_gpu.gd` on **NVIDIA GeForce RTX 4060** (`OpenGL API 3.3.0`, Compatibility Renderer) — exact values from `reports/premium_3d_planet_perf.json`:

| View | Resolution | Avg Frame (ms) | p95 Frame (ms) | Est. FPS | Draw Calls | VRAM Used | Active State |
|---|---|---:|---:|---:|---:|---:|---|
| `01_lod1_global_overview.png` | `1920×1080` | `5.65` | `10.02` | `176.9` | `416` | `292.6 MB` (`306,760,059 B`) | LOD 1 Global + 3D Continents + Varied Ranges/Dunes/Forests |
| `02_lod2_egypt_regional.png` | `1920×1080` | `5.58` | `9.20` | `179.3` | `371` | `292.6 MB` (`306,760,059 B`) | LOD 2 (`egypt_nile`, Dunes, Arches, Buttes, Pyramids, Galleys) |
| `03_lod3_alps_local_relief.png` | `1920×1080` | `10.80` | `18.95` | `92.6` | `351` | `303.3 MB` (`318,074,767 B`) | LOD 3 (`bohemia_alps`, Snow-Capped Alps + Dense Groves + Palazzo) |
| `04_north_pole_space_sun.png` | `1920×1080` | `5.41` | `5.65` | `184.8` | `226` | `303.4 MB` (`318,097,903 B`) | Polar Orbit (`+82° N`, Clean Scandinavia & Arctic) |
| `05_polar_antarctica_view.png` | `1920×1080` | `5.77` | `11.67` | `173.2` | `382` | `303.3 MB` (`318,051,631 B`) | Polar Orbit (`-82° S`) |
| `06_1366x768_europe_lod2.png` | `1366×768` | `8.32` | `47.79` | `120.2` | `341` | `295.3 MB` (`309,630,687 B`) | LOD 2 (`bohemia_alps`, Razor-Sharp Sweden, Dense EU Forests, Landmarks) |

All 6 OpenGL 3.3 screenshots (`01`..`06`) were visually inspected via `read_file`: verified razor-sharp Sweden/Baltic/UK coastlines, continuous dense 3D European & Nordic forests, unobscured Prague/Rome/Egypt markers, varied snow-capped mountains, dunes/arches/buttes, sailing galleys/caravels, `92.6–184.8 FPS`, and zero shader errors.

---

## 5. Automated Verification Results (Post-Final-Edit)

- `Godot --headless --import`: **PASS (`IMPORT_EXIT=0`)** across all 25 new `globe_diorama/*.glb` assets.
- `tools/verify_premium_planet_globe.gd`: **PASS (`EXIT=0`, 0 engine errors)** — `countries_count = 242`, LOD 1 -> LOD 2 -> LOD 3 (`local_patch_max_disp = 0.22320`), LRU eviction (`4` tiles, `2` evictions), polar `±84°`, and diorama telemetry (`landmarks: 30`, `mountains: 165`, `trees: 574`, `mesas: 74`, `ships: 6`, `cloud_puffs_3d: 64`).
- `tools/verify_world_globe_3d.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_campaign_visual_overhaul.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_loading_and_performance_matrix.gd` (isolated run): **PASS (`20 / 20 scenarios passed`, `MATRIX_EXIT=0`, 0 errors)**.
- `tools/capture_premium_planet_gpu.gd` (`--rendering-driver opengl3`): **PASS (`GPU_EXIT=0`)**.
- `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`: **PASS (`SECRET_EXIT=0`, `0` leaked credentials)**.

---

## 6. Known Limitations & Remaining Items

1. **LOD 2 First-Frame Upload Spike on `06_1366x768_europe_lod2`:** `p95_frame_ms = 47.79 ms` on the frame `bohemia_alps` uploads regional textures (`avg 8.32 ms = 120.2 FPS` overall).
2. **Human Desktop Playtest:** Live interactive keyboard/mouse playtest in the foreground desktop application has not yet been executed by the user.
