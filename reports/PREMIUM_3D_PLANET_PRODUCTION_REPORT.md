# LIALO — Premium 3D Planet / Globe Production Report (Waves 1–4: True 3D Sculpted Planet, POM, Shadows, Diorama & Krea Integration)

**Date:** 2026-12-15  
**Branch:** `feat/premium-3d-planet-globe` (`D:\downpour-godot-wt-globe`)  
**Engine / Renderer:** Godot `4.7.2.stable` — `GL Compatibility` (`OpenGL 3.3.0`)

---

## 1. Executive Summary & True 3D Architecture (Waves 1–4)

Transformed LIALO's 3D World Globe from a relief-textured sphere into a **sculpted multi-layered 3D planet** with raised landmasses, independent 3D oceans, real-time cast shadows, Steep Parallax Occlusion Mapping (POM), oblique Google-Earth zoom perspective, sculpted 3D Blender cumulus clouds, and full terrain-height grounding:

- **Wave 4 — True 3D Non-Flat Planet Overhaul:**
  - **Dual-Sphere Architecture (`EarthSphere` + `OceanSphere`):**
    - `EarthSphere` (`256×128`) lifts continental masses (`continent_lift = 0.040`), sinks deep ocean basins (`ocean_sink = 0.055`), displaces mountain chains (`relief_height = 0.240`), and **analytically recomputes vertex `NORMAL`** from neighbor finite differences in `shaders/globe_earth.gdshader`.
    - `OceanSphere` (`128×64`, `R = GLOBE_RADIUS = 5.4`, `shaders/globe_ocean.gdshader`) intersects the raised 3D continental cliffs at sea level with organic 3D-space noise wave ripples (zero grid/moiré), depth bathymetry, Fresnel sheen, and animated surf foam lines.
  - **Steep Parallax Occlusion Mapping (POM) & Slope Strata:**
    - Added seamless `1024×1024` RGBA [krea_terrain_height_ao.png](file:///D:/downpour-godot-wt-globe/assets/maps/krea_planet/krea_terrain_height_ao.png) (Tile #16 in `00_krea_assets_used_sheet.png`) packing normalized Mountain/Desert/Forest height (R/G/B) + multi-scale wrapped Cavity AO (A).
    - `shaders/globe_earth.gdshader` performs 5-step Steep POM + 2-step soft sunlight self-shadowing (`krea_pom_enabled = 1.0`, `13` samplers strictly within OpenGL 3.3 limits) plus automatic steep-cliff craggy granite shading (`cliff_w`).
  - **Upgraded LOD 3 Relief Patch (`PlanetLodStreamer`):**
    - Upgraded to `72×72` grid (`LOCAL_PATCH_BASE_OFFSET = 0.040`, `LOCAL_PATCH_ELEV_SCALE = 0.250`), preserves real geometric vertex normals (`v_geom_normal`) instead of flattening them, smooth-ramps coastal depth (`0.004..0.038`), and layers `krea_detail_normal_tex`, Cavity AO, cliff strata, and Alpine snowcaps.
  - **Real-Time Directional Shadows, Raking Key Light & Oblique 3D Zoom Tilt:**
    - `DirectionalLight3D` (`SHADOW_PARALLEL_2_SPLITS`, `light_energy = 1.78`, `shadow_opacity = 0.62`, raking cross-light `(0.24, 0.84, 0.48)`).
    - `EarthSphere` and all `GlobeSurfaceDiorama3D` landmarks, mountain peaks, forests, mesas, caravels, and Blender clouds cast live shadows (`cast_shadow = SHADOW_CASTING_SETTING_ON`).
    - `_update_camera_transform()` applies smooth `0° -> 42°` oblique camera tilt across `cam_dist` `9.5 -> 6.0` (polar-damped above `68°`), converging onto `focus_surface` so central country picking stays exact.
  - **Sculpted 3D Blender Clouds & Terrain-Grounded Diorama:**
    - Replaced `SphereMesh` cloud ellipsoids with 4 smoothed `MultiMeshInstance3D` Blender cumulus GLBs (`cloud_01.glb`, `cloud_02.glb`, `cloud_04.glb`, `cloud_06.glb`, 64 clouds total casting live shadows from `R = 5.76..5.86`, `CLOUDS_RADIUS = 5.74`, `ATMOS_RADIUS = 5.98`).
    - Every landmark, mountain peak, tree, and desert mesa samples `globe_woodcut_mask.png` via `_sample_terrain_altitude()` so every 3D asset sits anchored flush in the displaced terrain (`347` trees strictly on land, `0` in water).

- **Complete 16-Tile Krea Asset & Derived Relief Inventory (`00_krea_assets_used_sheet.png`):**
  1–6. `krea_biome_mountains_alps`, `krea_biome_desert_sahara`, `krea_biome_forest_europe`, `krea_biome_ocean_bathymetry`, `krea_biome_polar_tundra`, `krea_clouds_volumetric`
  7–10. `krea_space_nebula_sky`, `krea_celestial_moon`, `krea_celestial_sun`, `krea_celestial_gas_giant`
  11–14. `krea_prop_foliage_canopy`, `krea_prop_alpine_rock`, `krea_prop_galleon_wood`, `krea_prop_terracotta_masonry`
  15–16. `krea_terrain_detail_normal`, `krea_terrain_height_ao`

---

## 2. Krea Credit Expenditure Ledger (Cap: <= 600 / Wave 4 Authorization <= 500)

| Wave | Assets | Model & Settings | Starting Balance | Ending Balance | Monthly Credits Spent | Notes |
|---|---|---|---:|---:|---:|---|
| Wave 1 | Biomes (5) + Clouds (1) | `Krea 3` (`Fast`, `2K`) | `18,706` | `18,706` | `0` | Promo allowance |
| Wave 2 | Space Skybox + Moon + Sun + Gas Giant | `Nano Banana 3` (`Unlimited`) | `18,706` | `18,706` | `0` | Free `Unlimited` quota |
| Wave 3 | Prop Foliage (`NB3`) + 3 existing `NB3` wall/wood/brick textures + Sobel Normal | `Nano Banana 3` (`Unlimited`) + existing library | `18,706` | `18,706` | `0` | Free `Unlimited` + existing workspace assets |
| Wave 4 | `krea_terrain_height_ao.png` (Height+AO POM pack) + Blender `cloud_01/02/04/06.glb` + 3D shaders/camera | Derived from Krea biomes + Blender assets | `18,706` | `18,706` | `0` | `0` additional credits spent |
| **Total** | **16 Tiles + 4 Blender 3D Cloud Models** | — | **`18,706`** | **`18,706`** | **`0`** | `0` Monthly credits spent total |

---

## 3. Geographic Datasets & Attribution

- **Dataset:** Natural Earth `1:50m` Cultural & Physical Vector Data (`ne_50m_admin_0_countries.geojson`, `ne_50m_land.geojson`, `ne_50m_lakes.geojson`, `ne_50m_rivers_lake_centerlines.geojson`), cached under `tools/.cache_ne/`.
- **License:** Public Domain (`Natural Earth 1:50m`).

---

## 4. OpenGL 3.3 GPU Performance & Visual Verification (Wave 4 Final)

Captured with `tools/capture_premium_planet_gpu.gd` on **NVIDIA GeForce RTX 4060** (`OpenGL API 3.3.0`, Compatibility Renderer) — exact values from `reports/premium_3d_planet_perf.json`:

| View | Resolution | Avg Frame (ms) | p95 Frame (ms) | Est. FPS | Draw Calls | VRAM Used | Active State |
|---|---|---:|---:|---:|---:|---:|---|
| `01_lod1_global_overview.png` | `1920×1080` | `5.99` | `15.29` | `166.9` | `191` | `292.8 MB` (`307,007,943 B`) | LOD 1→2 Global + 3D Continents + Shadows + Blender Clouds |
| `02_lod2_egypt_regional.png` | `1920×1080` | `8.12` | `55.05` | `123.2` | `331` | `292.8 MB` (`307,008,423 B`) | LOD 2 (`egypt_nile`, Oblique 3D Egypt, Cliffs, Pyramids, Ocean) |
| `03_lod3_alps_local_relief.png` | `1920×1080` | `13.28` | `24.45` | `75.3` | `248` | `303.6 MB` (`318,323,131 B`) | LOD 3 (`bohemia_alps`, `max_disp = 0.25`, Roman Villa + Alps + Shadows) |
| `04_north_pole_space_sun.png` | `1920×1080` | `5.45` | `5.71` | `183.5` | `175` | `303.6 MB` (`318,346,267 B`) | Polar Orbit (`+82° N`, Polar Ice Relief + Ocean Swells) |
| `05_polar_antarctica_view.png` | `1920×1080` | `5.30` | `5.77` | `188.7` | `328` | `303.5 MB` (`318,299,995 B`) | Polar Orbit (`-82° S`, Polar Ice + Blender Clouds) |
| `06_1366x768_europe_lod2.png` | `1366×768` | `6.13` | `21.38` | `163.1` | `254` | `295.5 MB` (`309,879,051 B`) | LOD 2 (`bohemia_alps`, Oblique Europe, Prague Castle + Forests + Cliffs) |

All 6 OpenGL 3.3 GPU screenshots (`01`..`06`) and `00_krea_assets_used_sheet.png` were visually inspected via `read_file`: verified sculpted 3D coastlines rising from animated turquoise/cobalt water, zero ocean checkerboard/moiré artifact, oblique 3D camera framing in LOD 2 & LOD 3, directional shadows across ridges/clouds/landmarks, healthy `75.3–188.7 FPS`, and zero shader errors.

---

## 5. Automated Verification Results (Post-Final-Edit)

- `tools/verify_premium_planet_globe.gd`: **PASS (`EXIT=0`)** — `countries_count = 242`, EGY raycast pick with oblique camera tilt, LOD 1 -> LOD 2 -> LOD 3 (`local_patch_max_disp = 0.23701`), LRU eviction (`4` cached tiles, `2` evictions), polar `±84°` camera freedom, and diorama telemetry (`landmarks: 21`, `mountains: 166`, `trees: 347`, `mesas: 60`, `ships: 5`, `cloud_puffs_3d: 64`).
- `tools/verify_world_globe_3d.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_campaign_visual_overhaul.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_loading_and_performance_matrix.gd` (isolated run): **PASS (`20 / 20 scenarios passed`, `MATRIX_EXIT=0`)**.
- `tools/capture_premium_planet_gpu.gd` (`--rendering-driver opengl3`): **PASS (`GPU_EXIT=0`)**.
- `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`: **PASS (`SECRET_EXIT=0`, `0` leaked credentials)**.

---

## 6. Known Limitations & Remaining Items

1. **Coarse Coastal Facets on Small Mediterranean Islands at Extreme Oblique Zoom:** `EarthSphere` uses `256×128` (~`1.4°`) vertices to keep OpenGL 3.3 fillrate & shadows at `>= 75–188 FPS`; outside `6` `1024×1024` regional tiles (`LOD 3`), small islands such as Crete show stylized stepped cliffs when viewed close up obliquely.
2. **LOD 2 First-Frame Upload Hitch:** `02_lod2_egypt_regional.png` measured `p95_frame_ms = 55.05 ms` during first activation of `egypt_nile` tile textures and shadow cascades (`avg 8.12 ms = 123.2 FPS` overall).
3. **Human Desktop Playtest:** Live interactive keyboard/mouse playtest in the foreground desktop application has not yet been executed by the user.
