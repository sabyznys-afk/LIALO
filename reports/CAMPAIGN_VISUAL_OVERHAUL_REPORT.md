# LIALO — Campaign Visual Quality Overhaul Report

**Date:** 2026-12-14  
**Branch:** `feat/campaign-visual-quality-overhaul` (branched from `integration/world-globe-char-perf-overhaul` @ `311a04c`, descending from `origin/main` @ `186cbc0`)  
**Engine / Renderer:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), Windows Desktop (`1920x1080` & `1366x768`)  
**Measured Hardware:** `NVIDIA GeForce RTX 4060` (`OpenGL API 3.3.0 NVIDIA 610.88`)

---

## 1. Major Improvements Implemented

### A. Massive Planet Scale & Calibrated Navigation (`GlobalWorldGlobe3D`, `GlobeTravelTransition`)
- Scaled planetary world geometry from miniature `2.2` sphere to monumental `GLOBE_RADIUS = 5.4` (`CLOUDS_RADIUS = 5.50`, `ATMOS_RADIUS = 5.66`, `fov = 46.0`, `192×96` sphere), with camera distances `CAM_DIST_MIN = 6.55`, `CAM_DIST_DEFAULT = 10.15`, `CAM_DIST_MAX = 14.50` so default framing showcases planetary curvature, stars/aurora limb, and unclipped campaign pins while zoom reaches low-orbit detail.
- Calibrated orbital navigation (`ORBIT_SCROLL_STEP_DEG = 16.0`, ~5 scroll/orbit steps shift focus ~80° longitude from Europe toward Asia), bound `Shift + Mouse Wheel` / `Wheel Left/Right` / `Q` / `E` to continuous orbital scroll steps, and updated `GlobeTravelTransition` alignment/dive camera distances dynamically from `dest_pos.length()`.
- Upgraded `CampaignRouteNetwork.sample_route_points()` with spherical Catmull-Rom spline smoothing across geographic waypoints so unlocked campaign arcs flow cleanly over planetary terrain.

### B. Colorful 4K Cartography & Zoom-Invariant Coastlines (`generate_globe_cartography.py`, `globe_earth.gdshader`)
- Upgraded world map generation to `4096×2048` supersampled (`8192×4096` rasterized Natural Earth 50m land, lakes, and rivers) using strip-based `uint8` composition:
  - Geographically localized desert belts (Sahara, Arabian, Gobi, Thar, Mojave/Sonoran, Atacama, Outback), temperate & equatorial forest belts, 5-tier bathymetric ocean blues/turquoise reef shallows, and major mountain chains (Alps, Apennines, Pyrenees, Carpathians, Caucasus, Urals, Zagros, Himalayas, Kunlun, Altai, Rockies, Andes).
  - Antimeridian-wrapping smooth Gaussian-filtered Signed Distance Field (`SDF`, `0.5` iso-contour) in RGBA `globe_woodcut_mask.png` (`R = SDF`, `G = relief elevation`, `B = coastal shelf`, `A >= 1` moisture so `fix_alpha_border` cannot flood-corrupt RGB).
  - Disabled `process/fix_alpha_border` (`false`) and kept Lossless `compress/mode=0`, `mipmaps/generate=false` on `globe_woodcut_mask.png.import`.
- Implemented cubic Hermite SDF reconstruction (`sample_sdf_bicubic`) + `fwidth(sdf)` screen-space ink coastlines in `shaders/globe_earth.gdshader`, eliminating grid staircases and maintaining razor-sharp borders down to `CAM_DIST_MIN = 6.55`.

### C. Ten Layered Space Ambient Animations (`GlobeSpaceEnvironment`, `globe_aurora.gdshader`)
- Built `scripts/world/globe_space_environment.gd` orchestrating 10 staggered, Reduced-Motion-compliant ambient systems via `MultiMeshInstance3D` and shaders (`13` 3D draw calls total for the entire globe scene):
  1. `shooting_stars`
  2. `drifting_stars` (inner/outer differential parallax star spheres)
  3. `nebula_motion` (`shaders/globe_space_sky.gdshader`)
  4. `cosmic_dust`
  5. `atmospheric_pulses` (`shaders/globe_atmosphere.gdshader`)
  6. `polar_aurora` (`shaders/globe_aurora.gdshader`, OpenGL 3.3 `blend_add`)
  7. `distant_celestials` (orbiting moon & ringed planetoid)
  8. `meteor_showers` (rare multi-streak bursts + deterministic capture trigger)
  9. `solar_activity` (corona & subtle directional sun warmth modulation)
  10. `cloud_shadows_and_atmosphere` (synchronized dual-layer cloud advection between `globe_clouds.gdshader` and `globe_earth.gdshader`)

### D. Regional 3D Environments — Egypt, Rome & Cross-Campaign Kits
- Generated 28 seamless `512×512` woodcut PBR texture pairs (`albedo` + `normal`) under `assets/textures/regional_env/` (`tools/generate_regional_env_textures.py`) covering Egyptian limestone masonry, turquoise/gold sandstone frieze, mudbrick, Nile fertile soil, desert sand; Roman travertine, opus brick, fluted marble, terracotta barrel-tile roofs, Tuscan grass; Bohemian ashlar masonry & slate roofs; and 1929 Chicago Art Deco stone & brick.
- Upgraded `tools/blender_build_campaign_env_kits.py` with curved semicircular Roman arch bays (`bm_arch_bay`), fluted classical columns (`bm_fluted_column`), battered Egyptian cavetto pylons (`bm_cavetto_pylon`), stepped plinths, and crenellations; re-exported all 25 GLBs in `assets/models/env_kits/` using headless Blender `5.3.0`:
  - **Egypt Showcase:** `env_egypt_pyramid.glb` (9-course limestone pyramid, mortuary colonnade, guardian Sphinx, twin obelisks, turquoise/frieze accents), `env_egypt_temple.glb` (Karnak twin cavetto pylons, flagstaffs, hypostyle courtyard), `env_egypt_lighthouse.glb` (3-tier Pharos seawall, arched niches, fluted lantern, glowing brazier), `env_egypt_village.glb` (multi-story mudbrick windcatchers, granary domes, pergola).
  - **Rome Showcase:** `env_rome_colosseum.glb` (16-bay curved travertine arcades, broken front cutaway, hollow concentric cavea rings exposing sunken sand arena & brick hypogeum walls, bronze shields, velarium banners), `env_rome_temple.glb` (stepped podium stairs, 6-column hexastyle marble portico, bronze doors, terracotta pediment roof), `env_rome_aqueduct.glb` (2-tier Pont du Gard true curved arches, stone cutwaters, terracotta specus), `env_rome_villa.glb` (peristyle colonnade, turquoise impluvium basin, terracotta belvedere).
  - **Shared Uplift:** upgraded `env_medieval_castle.glb`, `env_pirate_fort.glb`, `env_chicago_tower.glb`, `env_sandstone_mesa.glb`.
- Upgraded `shaders/campaign_terrain_3d.gdshader` with triplanar normal mapping (`norm_low`, `norm_mid`, `norm_slope`), biome vertex color weights (fertile riverbanks, high plateaus, ambient occlusion), and steep-slope ink hatch gating; wired texture preloading into `WorldResourceManager._build_era_asset_paths()`.

---

## 2. Measured OpenGL 3.3 Performance (`reports/campaign_visual_overhaul_perf.json`)

| Scene / Benchmark (`1920x1080`) | Avg FPS | 1% Low FPS | Avg ms | p95 ms | p99 ms | Max ms | 3D Draw Calls | Total Draw Calls | VRAM (MB) | Open / Switch (ms) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Massive Planet Overview** (`globe_massive_1080p`) | 182.5 | 175.4 | 5.48 | 5.66 | 5.70 | 5.70 | 13 | 92 | 548.3 | 496.2 |
| **Extreme Zoom Coastline** (`globe_extreme_zoom_1080p`) | 179.9 | 176.2 | 5.56 | 5.64 | 5.68 | 5.68 | 13 | 91 | 548.3 | — |
| **Ancient Egypt & Greece** (`antika_1080p`) | 180.0 | 174.9 | 5.56 | 5.68 | 5.72 | 5.72 | 79 | 215 | 634.5 | 216.8 |
| **Imperial Rome** (`rim_1080p`) | 180.0 | 172.3 | 5.56 | 5.69 | 5.80 | 5.80 | 83 | 219 | 680.8 | 227.9 |
| **Medieval Bohemia** (`stredovek_1080p`) | 180.0 | 171.4 | 5.56 | 5.68 | 5.83 | 5.83 | 62 | 196 | 704.8 | 223.8 |
| **Age of Exploration (Caribbean)** (`objavy_1080p`) | 180.0 | 175.0 | 5.56 | 5.67 | 5.71 | 5.71 | 106 | 219 | 715.8 | 125.6 |
| **1929 Prohibition Chicago** (`prohibicia_1080p`) | 180.0 | 175.7 | 5.56 | 5.66 | 5.69 | 5.69 | 56 | 184 | 720.5 | 111.7 |
| **Live Async Loading Animation** (`loading_live_avg_fps`) | 128.3 | — | — | — | — | — | — | — | — | — |

- `WorldResourceManager` telemetry across all 5 region transitions: `107` completed loads, `0` failed loads, `0` blocked fallbacks prevented, avg cold load `1.318 ms`, avg cached hit `0.0033 ms`, process peak static/dynamic footprint `368.70 MB` (`estimated_mb = 255.49 MB` within `256.0 MB` budget).

---

## 3. Dual-Resolution Visual Verification & Automated Test Evidence

- **Before Screenshots:** `reports/campaign_visual_overhaul/before/` (`01_globe_overview.png`, `02_globe_terrain_closeup.png`, `03_globe_americas_closeup.png`, `05_region_egypt.png`, `06_region_rome.png`, `07_region_bohemia.png`, `08_region_caribbean.png`, `09_region_chicago.png`).
- **After Screenshots (Inspected at both `1920x1080` and `1366x768`):** `reports/campaign_visual_overhaul/after/{1920x1080,1366x768}/`:
  - `01_globe_massive_overview.png` — planetary scale, curved limb, deep space stars, Eastern route & pin framing.
  - `02_globe_zoom_mediterranean.png` & `03_globe_zoom_extreme_coastline.png` — razor-sharp cubic SDF coastlines at `CAM_DIST_MIN = 6.55` with zero box/stair-step artifacts.
  - `04_globe_orbit_5scroll_asia.png` — verified 5-scroll Europe-to-Asia focus shift across Himalayas & East Asia.
  - `05_globe_space_meteor_aurora.png` — polar aurora, meteor burst, cosmic dust, atmospheric limb.
  - `06_region_egypt_overview.png` & `07_region_egypt_closeup.png` — Giza Sphinx/Pyramids, Karnak pylons, Pharos, lush Nile banks & Sahara dunes.
  - `08_region_rome_overview.png` & `09_region_rome_closeup.png` — Open-bowl Colosseum arena & hypogeum, curved arches, Capitoline hexastyle temple, aqueduct, villas.
  - `10_region_bohemia.png`, `11_region_caribbean.png`, `12_region_chicago.png`.
- **Automated Regression Suites (all run after final edit, exit code 0):**
  - `tools/verify_campaign_visual_overhaul.gd` (`PASS`, 0 failures)
  - `tools/verify_loading_and_performance_matrix.gd` (`20 / 20 scenarios passed`, 0 failures)
  - `tools/verify_world_globe_3d.gd` (`PASS`, 0 failures)
  - `tools/verify_world_streaming_and_travel.gd` (`PASS`, 0 failures)
  - `tools/verify_v050_presentation_integration.gd` (`46 passed, 0 failed`)
  - `tools/verify_v050_character_state.gd` (`147 passed, 0 failed`)
  - `tools/verify_campaign_encounters.gd` (`695 passed, 0 failed`)
  - `tools/verify_save_migration.gd` (`12 passed, 0 failed`)
  - `python tools/verify_i18n.py --require-all-10` (`ALL CHECKS PASSED`, 3,765 keys × 10 locales, 100% glyph coverage)
  - `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` (`0 leaked credentials`)

### Scope & Human Verification Boundary
- Verified: Headless automated suites, OpenGL 3.3 RTX 4060 offscreen/windowed GPU captures across `1920x1080` and `1366x768`, real perf metrics, zero shader/runtime errors, i18n/secret hygiene.
- Awaiting Human Playtesting: Interactive foreground mouse/wheel orbit ergonomics across Europe -> Asia, visual sign-off on Egypt/Rome regional atmosphere during real campaign traversal, and merge approval onto `main`.
