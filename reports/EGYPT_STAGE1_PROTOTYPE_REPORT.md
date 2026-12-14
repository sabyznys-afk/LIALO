# LIALO — Stage 1 Egypt Regional 3D Environment Prototype Report

> **Approval Gate Status:** **AWAITING EXPLICIT USER REVIEW & APPROVAL.** Stage 2 (World Globe overhaul), Rome/Italy rebuild, remaining campaigns, Power Cards rebalance, and story progression have **NOT** been started per Approval-Gated Production rules.

---

## 1. Editable Source Files & Godot Scene Integration

- **Master Editable Blender Source:** [`assets/source/environments/egypt_stage1/egypt_stage1_prototype.blend`](../assets/source/environments/egypt_stage1/egypt_stage1_prototype.blend) (`2,591 KB`, Blender `5.3.0`, organized collections: `Terrain_and_Water`, `Hero_Monuments_and_Settlement`, `Vegetation_and_Framing`; `.gdignore` keeps Godot `--import` cleanly separated from Blender binary import).
- **Procedural Asset Builders:**
  - [`tools/generate_egypt_stage1_textures.py`](../tools/generate_egypt_stage1_textures.py) — Generates 16 seamless `1024×1024` tileable Woodcut Renaissance albedo + tangent normal maps via isotropic 2D FFT spectral synthesis + sandstone strata.
  - [`tools/blender_build_egypt_stage1_prototype.py`](../tools/blender_build_egypt_stage1_prototype.py) — Deterministic headless Blender builder exporting 12 multi-LOD `.glb` assets, `COLOR_0` biome/water weights, and [`egypt_scatter_manifest.json`](../assets/models/environments/egypt_stage1/egypt_scatter_manifest.json).
- **Dedicated Preview Scene & Controller:**
  - Scene: [`scenes/experimental/egypt_stage1_preview.tscn`](../scenes/experimental/egypt_stage1_preview.tscn)
  - Controller: [`scripts/experimental/egypt_stage1_preview.gd`](../scripts/experimental/egypt_stage1_preview.gd) (`EgyptStage1Preview`)
  - Shaders (OpenGL 3.3 / GL Compatibility):
    - [`shaders/egypt_stage1_terrain.gdshader`](../shaders/egypt_stage1_terrain.gdshader)
    - [`shaders/egypt_stage1_nile_water.gdshader`](../shaders/egypt_stage1_nile_water.gdshader)
    - [`shaders/egypt_stage1_cloud.gdshader`](../shaders/egypt_stage1_cloud.gdshader)
- **Live Preview Command (PowerShell, isolated sandbox off `main`):**
  ```powershell
  & "C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --rendering-driver opengl3 --path "D:\downpour-godot-wt-globe" "res://scenes/experimental/egypt_stage1_preview.tscn"
  ```
  - Controls: Keys `[1]..[5]` camera presets · `LMB` orbit · `RMB / WASD` pan · `Mouse Wheel` zoom · `[H]` toggle telemetry HUD.

---

## 2. Exported Multi-LOD Assets & Geometry Audit

Validated via `node D:\AIDevToolkit\global\mesh\validate.js` (**0 errors, 0 warnings** across terrain, water, and hero landmarks; metadata in [`assets/models/environments/egypt_stage1/egypt_asset_audit.json`](../assets/models/environments/egypt_stage1/egypt_asset_audit.json)):

| Asset (`assets/models/environments/egypt_stage1/`) | Triangles | Materials | UV / Vertex Data | File Size |
| :--- | ---: | ---: | :--- | ---: |
| `egypt_terrain_lod0.glb` | 73,728 | 1 | UVMap + `COLOR_0` RGBA biomes | 2,033 KB |
| `egypt_terrain_lod1.glb` | 14,112 | 1 | UVMap + `COLOR_0` RGBA biomes | 394 KB |
| `egypt_nile_water.glb` | 8,960 | 1 | Flow-UV + `COLOR_0` depth/shore/shoal | 254 KB |
| `egypt_landmarks_hero_lod0.glb` | 3,546 | 13 | Planar UVs, embedded bases | 210 KB |
| `egypt_landmarks_hero_lod1.glb` | 3,146 | 13 | Reduced courses & columns | 190 KB |
| `egypt_palm_a_lod0.glb` / `lod1.glb` | 720 / 184 | 3 / 2 | Curved trunk + 14 / 8 arched fronds | 30 / 9 KB |
| `egypt_palm_b_lod0.glb` / `lod1.glb` | 720 / 184 | 3 / 2 | Lean variant + date clusters | 30 / 9 KB |
| `egypt_reeds.glb` | 504 | 1 | 14-stalk papyrus tuft | 28 KB |
| `egypt_acacia_scrub.glb` | 276 | 3 | Branch + 3-canopy + desert stones | 15 KB |
| `egypt_cloud_bank.glb` | 320 | 1 | Perimeter volumetric mist silhouette | 12 KB |

**Instanced MultiMesh Counts (`egypt_scatter_manifest.json`):** `230` Date Palms (`115` Variant A + `115` Variant B), `420` Shoreline Papyrus Reeds, `95` Eastern Wadi Acacia & Rock Scrubs, `18` Perimeter Horizon Clouds.

---

## 3. Technical Architecture Summary

1. **Multi-Biome Sculpted 3D Relief (`140 × 140 m`):** Continuous terrain function (`eval_egypt_terrain`) carves a sweeping S-curved Nile riverbed (`Y = -2.25 m` thalweg) widening toward a braided northern Delta + fertile mid-river island, flanked by an alluvial emerald floodplain belt, raised Giza limestone shelf (`Y = +4.15 m`), C1-smooth asymmetric Sahara sand dunes (western erg), and terraced Mokattam/Nubian eastern sandstone escarpment cliffs with a dry wadi canyon.
2. **4-Biome Tri-Planar Macro/Micro Detail Shader (`egypt_stage1_terrain.gdshader`):** Blends `1024×1024` seamless textures (`fertile`, `dune`, `bedrock`, `wet_silt`) from `COLOR_0` biome channels + world slope physics + view-distance micro-detail ramp (`macro_scale = 0.075` → `micro_scale = 0.38`) + restrained woodcut cross-hatching strictly on steep cliffs (`slope >= 0.48`).
3. **Flowing Translucent Nile 3D Water (`egypt_stage1_nile_water.gdshader`):** Driven by baked per-vertex bathymetry (`COLOR_0.r`), shoreline mask (`COLOR_0.g`), and sandbar shoals (`COLOR_0.b`) with animated multi-octave downstream ripples, tangent-independent world-space normal perturbation, depth-absorbed indigo-to-turquoise gradient, bank-hugging animated foam, and shoreline alpha feathering revealing submerged quay stairs.
4. **Architectural Hero Composition (`egypt_landmarks_hero_lod0/1`):** Great Pyramid of Khufu (16 stepped limestone courses + gleaming electrum pyramidion + Lapis-gold Mortuary Chapel), Queen's Pyramid, carved limestone Great Sphinx (lapis-gold Nemes crown, Uraeus, red granite Dream Stele, outstretched paws), inclined masonry causeway, twin-pylon Valley Temple (gold-capped obelisks, flags, 8-column papyrus hypostyle court), stepped Harbor Quay with lit bronze braziers, two lateen-rigged Nile feluccas, and a north-bank mudbrick hamlet with twin domed granaries.
5. **Async Resource Prewarm & MultiMesh Instancing:** Textures prewarm non-blockingly via `WorldResourceManager.request_batch_async("egypt_stage1_preview", ..., TIER_2_ACTIVE_REGION, "antika")`; 745 foliage instances render via `MultiMeshInstance3D` with distance-based LOD visibility ranges (`56–64 m` LOD0 → LOD1 switch).

---

## 4. Live GPU OpenGL 3.3 Verification & Measurements

Measured on **NVIDIA GeForce RTX 4060 (OpenGL 3.3.0 / GL Compatibility)** via [`tools/capture_egypt_stage1_preview_gpu.gd`](../tools/capture_egypt_stage1_preview_gpu.gd) (source data: [`reports/world_renaissance_stage1_egypt_perf.json`](world_renaissance_stage1_egypt_perf.json)):

- **Scene Cold Geometry + Material Build:** `50.8 ms` · **Async Batch Prewarm Kickoff:** `337.8 ms` · **Full Boot Time:** `1817.7 ms`
- **VRAM Footprint:** Baseline `14.1 MB` → Peak Loaded Scene `132.8 MB` (`43.4 MB` static GPU buffers)
- **Live 1920×1080 Frame Timing & Draw Calls:**
  - **1: High Regional Overview:** `180.0 FPS` avg (`5.56 ms/frame`), `175.9 FPS` 1% low (`5.68 ms` p99), `49` draw calls
  - **3: Great Pyramid & Sphinx Hero:** `180.0 FPS` avg (`5.56 ms/frame`), `175.4 FPS` 1% low (`5.70 ms` p99), `48` draw calls
  - **4: Close-Up Sahara Dunes & Strata:** `180.2 FPS` avg (`5.55 ms/frame`), `109.3 FPS` 1% low (`9.15 ms` p99), `20` draw calls
- **Failures:** `[]` (0 shader errors, 0 script errors)

### Visual Captures (`1920×1080` & `1366×768`)
- Overview (`1080p`): [`01_regional_overview.png`](world_renaissance_stage1_egypt/1920x1080/01_regional_overview.png) · Overview (`768p`): [`01_regional_overview.png`](world_renaissance_stage1_egypt/1366x768/01_regional_overview.png)
- Mid Valley & Causeway (`1080p`): [`02_nile_valley_mid.png`](world_renaissance_stage1_egypt/1920x1080/02_nile_valley_mid.png)
- Hero Pyramid & Sphinx (`1080p`): [`03_giza_sphinx_hero.png`](world_renaissance_stage1_egypt/1920x1080/03_giza_sphinx_hero.png)
- Close-Up Dunes & Relief (`1080p`): [`04_closeup_terrain_dunes.png`](world_renaissance_stage1_egypt/1920x1080/04_closeup_terrain_dunes.png)
- Close-Up Nile Water, Quay & Felucca (`1080p`): [`05_closeup_nile_water_quay.png`](world_renaissance_stage1_egypt/1920x1080/05_closeup_nile_water_quay.png)
- Overview + Telemetry HUD (`1080p`): [`06_overview_with_hud.png`](world_renaissance_stage1_egypt/1920x1080/06_overview_with_hud.png)

---

## 5. Remaining Limitations & Next Steps (Awaiting Approval)

1. **Human Visual Review Pending:** Although live OpenGL renders were visually inspected internally across both resolutions, Stage 1 awaits **your explicit human visual approval** before proceeding.
2. **Diorama Horizon Seam at Northern Border (`Z = -70`):** The sculpted `140 × 140 m` benchmark connects into an outer horizon apron and curved northern Delta ribbon, leaving a slight step transition at `Z = -70` along the green floodplain edge; in full Stage 3 integration, fog/cloud framing or terrain skirt blending will conceal campaign borders seamlessly.
3. **Single Benchmark Settlement vs. Full 10-Station Region:** Per Stage 1 scope rules, this prototype builds one cohesive monumental Nile-Giza composition + riverside hamlet rather than the full multi-city Egypt campaign map (10 distinct stops/settlements planned for Stage 3/4 after approval).
4. **Monumental Masonry Block Composition:** Hero architecture uses clean crisp faceted masonry primitives rather than ZBrush-sculpted broken cliff overhangs or ruined Sphinx nose erosion passes.
5. **Runtime Resource Leaks Warning:** Pre-existing headless exit reports `14 ObjectDB instances` telemetry warning on teardown (unchanged baseline behavior).
