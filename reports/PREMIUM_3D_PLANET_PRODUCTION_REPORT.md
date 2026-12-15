# LIALO — Premium 3D Planet / Globe Production Report (Waves 1–6: 5× Massive Planet, Egypt Overhaul, 10s Constructing 3D Bridge & Comic Removal)

**Date:** 2026-12-15  
**Branch:** `feat/premium-3d-planet-globe` (`D:\downpour-godot-wt-globe`)  
**Engine / Renderer:** Godot `4.7.2.stable` — `GL Compatibility` (`OpenGL 3.3.0`)

---

## 1. Executive Summary & Wave 6 Upgrades

Wave 6 transforms the World Globe from a compact diorama sphere (`GLOBE_RADIUS = 5.4`) into a **5× larger planet (`GLOBE_RADIUS = 27.0`)**, resolves European crowding and cluttered landmarks, overhauls Egypt's silhouette and terrain palette, replaces the flat route ribbon with a **real 3D stone-and-timber arched bridge building over 10.0 seconds**, disables motion-comic playback (`COMICS_ENABLED = false`), and delivers a dedicated World Globe soundtrack prompt.

### Key Wave 6 Changes

1. **5× Planet Scale (`GLOBE_RADIUS: 5.4 -> 27.0`):**
   - Scaled `scripts/ui/global_world_globe_3d.gd` (`GLOBE_RADIUS = 27.0`, `CLOUDS_RADIUS = 28.45`, `ATMOS_RADIUS = 29.60`, `CAM_DIST_MIN = 29.8`, `CAM_DIST_DEFAULT = 48.0`, `CAM_DIST_MAX = 72.5`, `_camera.far = 700.0`, `directional_shadow_max_distance = 75.0`, sky dome `370.0`, normalized `cam_altitude`), `scripts/world/globe_space_environment.gd` (`_scale_factor = _planet_radius / 5.4`), `scripts/world/planet_lod_streamer.gd` (`DIST_REGIONAL_THRESHOLD = 44.0`, `DIST_LOCAL_THRESHOLD = 34.5`, matched local patch elevation displacement `0.720`), `scripts/world/globe_travel_transition.gd`, `shaders/globe_earth.gdshader` (`uniform float globe_radius = 27.0`), and `scripts/world/globe_surface_diorama_3d.gd`.
2. **Egypt Detail, Palette Separation & Uncluttered Europe:**
   - **New Blender 5.3 Egyptian Monument Kits (`tools/blender_build_globe_diorama_kit.py`):**
     - `globe_landmark_giza_complex.glb` (Khufu, Khafre, Menkaure + 2 Queen's pyramids, Great Sphinx, ceremonial causeway, and twin gold-tipped obelisks grounded directly without an artificial flat saucer).
     - `globe_landmark_step_pyramid.glb` (6-tier Saqqara Step Pyramid of Djoser with perimeter enclosure).
     - `globe_landmark_karnak_temple.glb` (twin pylons, hypostyle column hall, obelisks, sacred turquoise pool).
   - **Shader & Terrain Separation (`shaders/globe_earth.gdshader`, 13 fragment samplers <= 16 limit):** Luminous pale Saharan champagne-gold sand (`k_des`), distinctly contrasted terracotta desert sandstone escarpments (`k_des_ridge`), emerald Nile Valley & Delta ribbon (`nile_w`), cooler slate/granite mountains with jagged alpine snowlines, and balanced LOD 2 regional color blending + softened valley hillshade floor (`0.56`).
   - **Landmark Curation (`scripts/world/globe_surface_diorama_3d.gd`):** Removed out-of-place `globe_landmark_renaissance_palace.glb` (northern Italy/Alps), floating `env_rome_aqueduct.glb`, and Cairo minaret citadel; added `_is_near_landmark(...)` clearance so forest groves, mountains, and desert formations frame cities without swallowing them (`landmarks: 26`, `mountains: 154`, `trees: 389`, `mesas: 74`, `ships: 6`, `cloud_puffs_3d: 64`).
   - **LOD 3 Alps Slope Lighting (`scripts/world/planet_lod_streamer.gd`):** Blended surface sphere normal with slope normal (`mix(v_sphere_n, v_geom_normal, 0.45)`) to eliminate pitch-black shadowed alpine faces.
3. **Real 3D Constructing Stone Arch Bridge (`10.0s` Unlock Animation):**
   - Exported `globe_bridge_arch_span.glb` (`BridgeStone`, `BridgeDeckWood`, `BridgeMarbleTrim`, `GoldTrim`) and `globe_bridge_pier_tower.glb` in Blender 5.3.
   - Replaced the flat `ImmediateMesh` colored line in `GlobalWorldGlobe3D._rebuild_chronology_arcs()` with batched `CampaignBridgeArchesMM` + `CampaignBridgePiersMM` across great-circle spans (`arch_count = 27`, `pier_count = 10` on `antika_to_rim`), setting `_unlock_anim_duration = 10.0` so bastion piers and stone arches rise progressively along the Mediterranean route with golden masonry construction highlights (`antika_to_rim` starting waypoint adjusted clear of Giza plateau in `scripts/world/campaign_route_network.gd`).
4. **Comics Disabled (`COMICS_ENABLED = false`):**
   - Gated off active comic cutscenes and Codex replay rows cleanly in `scripts/downpour_root.gd` and `scripts/ui/chronicle_codex_panel.gd` without breaking `SaveStore` v3 compatibility.
5. **World Globe Music Prompt:**
   - Added [`reports/premium_3d_planet/WORLD_GLOBE_MUSIC_PROMPT.md`](premium_3d_planet/WORLD_GLOBE_MUSIC_PROMPT.md) calibrated to `SOUNDTRACK_AUDIT.md` acoustic Renaissance ensemble & `-16 LUFS` target.

---

## 2. Krea Credit Expenditure Ledger (Cap: <= 500 Credits / Monthly Credits: 0)

| Wave | Assets / Actions | Source / Model | Starting Balance | Ending Balance | Monthly Credits Spent |
|---|---|---|---:|---:|---:|
| Waves 1–4 | 16 Planet/Prop/Relief Tiles (`00_krea_assets_used_sheet.png`) + 4 Blender Clouds | `Krea 3`, `Nano Banana 3` (`Unlimited`), Sobel/AO | `18,706` | `18,706` | `0` |
| Wave 5 | 25 Multi-Material Blender 3D Globe Diorama GLBs | Headless Blender 5.3 + Krea surface skinning | `18,706` | `18,706` | `0` |
| Wave 6 | Krea 3D check stalled on `webview_browser` (terminated by 300s watchdog, `0` gens); fallback to 30 Blender 5.3 GLBs (`+5` Giza/Karnak/Step/Bridge) | Headless Blender 5.3 + existing Krea textures | `18,706` | `18,706` | `0` |
| **Total** | **16 Krea/Derived Tiles + 34 Sculpted Blender 3D Models** | — | **`18,706`** | **`18,706`** | **`0`** |

---

## 3. Geographic Datasets & Attribution

- **Dataset:** Natural Earth `1:50m` Cultural & Physical Vector Data (`ne_50m_admin_0_countries.geojson`, `ne_50m_land.geojson`, `ne_50m_lakes.geojson`, `ne_50m_rivers_lake_centerlines.geojson`), cached under `tools/.cache_ne/`.
- **License:** Public Domain (`Natural Earth 1:50m`).

---

## 4. OpenGL 3.3 GPU Performance & Visual Verification (Wave 6 Final)

Captured with `tools/capture_premium_planet_gpu.gd` on **NVIDIA GeForce RTX 4060** (`OpenGL API 3.3.0`, Compatibility Renderer) — exact values from `reports/premium_3d_planet_perf.json`:

| View | Resolution | Avg Frame (ms) | p95 Frame (ms) | Est. FPS | Draw Calls | VRAM Used | Active State |
|---|---|---:|---:|---:|---:|---:|---|
| `01_lod1_global_overview.png` | `1920×1080` | `10.49` | `17.07` | `95.4` | `359` | `300.4 MB` (`315,030,367 B`) | LOD 1 Global 5× Planet + Egypt→Rome 3D Bridge |
| `02_lod2_egypt_regional.png` | `1920×1080` | `5.46` | `8.32` | `183.2` | `335` | `300.4 MB` (`315,030,367 B`) | LOD 2 (`egypt_nile`, Giza Pyramids, Nile Green, Sahara Gold vs Terracotta) |
| `03_lod3_alps_local_relief.png` | `1920×1080` | `10.37` | `12.63` | `96.4` | `345` | `305.9 MB` (`320,766,831 B`) | LOD 3 (`italy_rome`, Alps Jagged Snowline Relief + Clean Italy) |
| `04_north_pole_space_sun.png` | `1920×1080` | `5.60` | `10.04` | `178.6` | `200` | `305.9 MB` (`320,775,327 B`) | Polar Orbit (`+82° N`, Clean Arctic & Scandinavia) |
| `05_polar_antarctica_view.png` | `1920×1080` | `5.25` | `5.74` | `190.4` | `347` | `305.9 MB` (`320,729,535 B`) | Polar Orbit (`-82° S`) |
| `06_1366x768_europe_lod2.png` | `1366×768` | `6.40` | `21.49` | `156.2` | `322` | `303.2 MB` (`317,900,995 B`) | LOD 2 (`bohemia_alps`, Spacious Uncluttered Europe & Coastlines) |
| `07_bridge_building_mid_unlock.png` | `1920×1080` | `6.20` | `18.49` | `161.3` | `357` | `312.7 MB` (`327,843,757 B`) | 3D Stone Bridge Mid-Build (`55%`, `16` Arches / `6` Piers) |

All 7 OpenGL 3.3 screenshots (`01`..`07`) were visually inspected via `read_file` after our final polish pass: verified 5× planetary scale, uncluttered European continents, unmistakable Giza Pyramid Complex + Step Pyramid + Karnak Temple + Alexandria Lighthouse, crisp golden Saharan sands vs terracotta mountains & emerald Nile corridor, jagged alpine mountain relief, `95.4–190.4 FPS`, and the 3D stone-and-timber arched bridge physically constructing across the Mediterranean (`07_bridge_building_mid_unlock.png`).

---

## 5. Automated Verification Results (Post-Final-Edit)

- `Godot --headless --import`: **PASS (`EXIT=0`)** across all 30 `globe_diorama/*.glb` assets.
- `tools/verify_premium_planet_globe.gd`: **PASS (`EXIT=0`)** — `GLOBE_RADIUS = 27.0`, `COMICS_ENABLED = false`, `countries_count = 242`, LOD 1 -> LOD 2 -> LOD 3 (`local_patch_max_disp = 0.6838`), LRU eviction (`4` tiles, `2` evictions), polar `±84°` (`|y| > 46`), diorama (`landmarks: 26`, `mountains: 154`, `trees: 389`, `mesas: 74`, `ships: 6`, `cloud_puffs_3d: 64`), and 3D bridge (`arch_count: 27`, `pier_count: 10`, `unlock_duration_sec: 10.0`, mid-unlock progressive build verified).
- `tools/verify_world_globe_3d.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_campaign_visual_overhaul.gd`: **PASS (`EXIT=0`)**.
- `tools/verify_loading_and_performance_matrix.gd` (isolated `LIALO_TEST_PROFILE_DIR`): **PASS (`20 / 20 scenarios passed`, `EXIT=0`)**.
- `tools/capture_premium_planet_gpu.gd` (`--rendering-driver opengl3`): **PASS (`EXIT=0`, `0` shader/runtime errors)**.
- `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`: **PASS (`EXIT=0`, `0` leaked credentials)**.

---

## 6. Known Limitations & Remaining Items

1. **Human Desktop Playtest Pending:** Live interactive mouse/keyboard/UI playtest in the foreground desktop game has not yet been executed by the user.
2. **Optional Audio Track Generation:** The World Globe soundtrack prompt in `WORLD_GLOBE_MUSIC_PROMPT.md` still awaits external audio generation and `bgm_campaign_map.ogg` placement + `verify_audio_mix.gd` check if replacing the current track.
3. **Krea 3D Web UI Stall:** Antigravity `webview_browser` stalled on script execution at the 300s watchdog, so Krea 3D could not be used; high-detail procedural multi-material Blender 5.3 models were used instead (`0` Krea credits spent).
