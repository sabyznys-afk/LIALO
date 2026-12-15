# LIALO — 3D Globe & Regional Map Visual Upscale Plan (Handoff for Neon)

> [!IMPORTANT]
> **EXECUTION HANDOFF NOTICE:**
> The foundational fixes in this branch (`feat/premium-3d-planet-globe`) were implemented by **Hydrogen** as a baseline pass. **This work MUST be upscaled and finished by Neon** (higher-fidelity 3D assets, sharper high-res textures/shaders, full OpenGL 3.3 multi-resolution GPU visual inspection, and interactive feel tuning).

---

## 1. User Direction & Quality Targets

1. **Minimalist 3D Globe HUD (`scripts/ui/global_world_globe_3d.gd`)**
   - Keep **only** a small `LOBBY` button in the top-left corner (`78×28`).
   - Hide all other top-bar elements (`title_box`, `pill`, `_deck_btn`, `_shop_btn`, `_codex_btn`) and `_country_badge_panel`.
   - Hide `_dossier_panel` (`ENTER ERA`) by default; reveal it **only when hovering** a campaign pin/location.
   - **Neon Upscale:** Refine hover hysteresis/transition polish, pin tooltip readability, and ensure keyboard/gamepad focus also reveals the hovered era cleanly.

2. **Clean Earth & Wider Zoom-Out (`scripts/ui/global_world_globe_3d.gd`)**
   - Remove the two orbital rings around Earth (`ArmillaryMeridianRing` and `ArmillaryHorizonRing`).
   - Increase `CAM_DIST_MAX` from `72.5` to `108.0` so the player can zoom out to view the full planet cleanly (bounded, not infinite).
   - **Neon Upscale:** Tune FOV/orbit damping curves at `CAM_DIST_MAX = 108.0` so full-planet framing feels cinematic.

3. **Volumetric 3D Clouds & Fog-of-War (`tools/blender/build_detailed_cumulus_clouds.py`, `scripts/world/globe_surface_diorama_3d.gd`, `shaders/globe_clouds.gdshader`)**
   - Eliminate simple round/spherical cloud blobs ("kruhy"): sculpted multi-lobe cumulus clusters (`cloud_01.glb`, `cloud_02.glb`, `cloud_04.glb`, `cloud_06.glb`) in Blender 5.3.
   - Reduce thin drifting mist (`globe_clouds.gdshader`) when zoomed out; fade mist in mainly on close zoom (`cam_altitude`).
   - Place dense white 3D cumulus cloud banks over **all unvisited/locked regions** while keeping unlocked/visited regions clear.
   - **Neon Upscale (10× Detail):** Upscale cloud geometry/normals/subsurface rim-lighting and soft-edge alpha feathering (or multi-layered volumetric cloud shader) so 3D clouds look genuinely sculpted, soft-edged, and 10× more detailed rather than faceted low-poly meshes.

4. **Eliminate Globe Surface Morphing, Static Dunes & Low Zoomed-Out Quality (`shaders/globe_earth.gdshader`, `shaders/globe_ocean.gdshader`, `scripts/world/globe_surface_diorama_3d.gd`)**
   - Fixed `pom_depth` (`0.026`) and constant `NORMAL_MAP_DEPTH` / micro-detail weights so zooming never morphs or slides terrain textures.
   - Added sphere-locked wind-sculpted desert dune ridges (`noise3_s(n * 32.0)` + `sin(...)`) so dunes scale with the sphere instead of looking static.
   - Sharpened ocean bathymetry shelf contrast & multi-octave wave normals (`globe_ocean.gdshader`).
   - **Neon Upscale:**
     - Upgrade Globe 3D **pyramids, mountains, and trees** (`assets/models/globe_diorama/` + `globe_surface_diorama_3d.gd`) to match the visual crispness of the bridge (`globe_bridge_arch_span.glb`).
     - Ensure zoomed-out Earth continent textures & relief remain razor-sharp at orbital distances without LOD popping.

5. **Regional Map (Egypt & Rome) — Eliminate Pixelation, Texture Swimming & Upgrade Desert (`shaders/regional_map_woodcut.gdshader`, `shaders/desert_heat_haze.gdshader`, `shaders/egypt_campaign_terrain.gdshader`, `shaders/rome_campaign_terrain.gdshader`)**
   - Disabled per-pixel `FRAGCOORD` noise (`paper_grain = 0.0`) and 1px screen-space edge aliasing (`edge_strength = 0.0`) in `regional_map_woodcut.gdshader`.
   - Stopped heat-haze vertex/UV wobble in `desert_heat_haze.gdshader`.
   - Fixed normal-map UV swimming by blending fixed `macro_scale` and `micro_scale` samples instead of interpolating UV scale by `v_view_dist`.
   - **Neon Upscale:** Generate/upscale higher-resolution desert sand albedo/normal maps (`egypt_desert_*`) and verify zero pixelation or texture swimming in live OpenGL 3.3 captures at `1366×768` and `1920×1080`.

6. **3D Expedition Road & Automatic River Bridges (`scripts/ui/regional_map_25d.gd`, `scripts/world/egypt_campaign_world_builder.gd`, `scripts/world/rome_campaign_world_builder.gd`)**
   - Removed 2D dashed trail lines (`_draw_dashed_segment` in `_RegionalTrailCanvas`).
   - Upgraded `_build_desert_roads` and `_build_via_appia_roads` with curbed stone road geometry and automatic arched 3D stone bridges + river piers wherever the road crosses the Nile or Tiber.
   - **Neon Upscale:** Add progressive/unlocked bridge construction state when the player reaches the riverbank stage, plus finer stone slab/arch/timber detailing and GPU screenshot verification.

---

## 2. Verification & Acceptance Gates for Neon

Before marking this milestone complete, Neon MUST run and visually inspect:
- `verify_egypt_rome_campaigns.gd`
- `verify_premium_planet_globe.gd`
- `verify_world_globe_3d.gd`
- `verify_campaign_encounters.gd`
- `verify_loading_and_performance_matrix.gd`
- `python tools/i18n/verify_i18n.py --require-all-10`
- `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan`
- **OpenGL 3.3 Dual-Resolution GPU Captures (`1366×768` & `1920×1080`)** of:
  - Zoomed-out & zoomed-in Globe (hovering pin, locked region clouds, Egypt/Rome surface relief)
  - Egypt & Rome regional maps (desert quality, 3D paved road, Nile/Tiber 3D bridges)
