# Pre-Merge Campaign Map Environments & Landmark Interaction Review

**Scope:** `scripts/ui/regional_env_diorama_25d.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`  
**Verification Evidence:** Automated Headless (`verify_campaign_overhaul.gd` **215/215**, `verify_v042_world_identity.gd` **134/134**) + Visually Inspected OpenGL 3.3 screenshots at `1366×768` and `1920×1080` (`docs/art_review/assets/pre_merge/`).

---

## 1. Environment Overhaul (2.5D Sculpted World vs Legacy Flat Parchment)

- **Medieval Europe (`region_stredovek`, benchmark):** Rebuilt in [`regional_env_diorama_25d.gd`](../../scripts/ui/regional_env_diorama_25d.gd) as an opaque `52×34` vertex-colored `ArrayMesh` relief terrain with Vltava river channel, timber/stone bridges, winding cobblestone routes between all 10 stops, `MultiMeshInstance3D` 3-tier forests (~210 spruce cones, broad oaks, alpine hills, boulders, cottage clusters), and 10 unique compound monuments (`Paris Twin-Spire Cathedral`, `Nuremberg Imperial Bastion`, `Kutna Hora Alchemist Sphere`, `Prague Royal Chamber` GLB Boss).
  - **Measured (`1366×768` / `1920×1080`):** `186` draw calls (`< 450` target), `1,531` nodes, `<= 2` active lights (`DirectionalLight3D` + `_focus_light`).
- **Ancient Egypt & Greece (`region_antika`):** Sculpted Nile corridor, Giza plateau dunes, palm `MultiMeshInstance3D` groves, desert rock outcrops, pyramids, obelisks, colonnaded temples, and Giza Boss GLB (`185` draw calls at both resolutions).
  - *Visual note from PNG inspection:* Directional highlight on sand/white temple stones runs bright in desert highlights; typography and location separation remain legible.
- **Imperial Rome (`region_rim`):** Tyrrhenian Sea channel, northern terracotta aqueduct colonnade, cypress/villa `MultiMeshInstance3D` clusters, Capua arena, Vesuvius villa cone, columned forum temples, and Colosseum (`landmark_rim.glb`).
  - *Pre-merge catch & fix:* Initial capture measured **`731` draw calls** due to unbatched submeshes inside `landmark_rim.glb` and landmark monuments. Wrapping each landmark's static monument/GLB geometry in `MonumentStatic` + `MeshBatchHelper.merge_static_meshes(..., "landmark_mon_<era>_<idx>")` cut draw calls by **`-74.6%`** to **`186` draw calls** (keeping `< 450` headroom wide open).
- **Age of Piracy (`region_objavy`):** [`pirate_ocean_map_3d.gd`](../../scripts/ui/pirate_ocean_map_3d.gd) maintains the 3D shader-rippled ocean, 3 rocking pirate galleons (`LivingPennant_*` flutter), differentiated wharfs/warehouses/bastions/lighthouses for intermediate stops, and Port Royal Boss Island with rotating golden lighthouse sweep (`PortRoyalLighthousePivot` tagged `no_batch` so rotation stays live).
  - *Pre-merge catch & fix:* Batching each static island rock/buoy/ship hull/Port Royal Island via `MeshBatchHelper` crushed draw calls from the pre-repair `1,074` baseline (`493` pre-ship-batching) down to **`166` draw calls** (`-84.5%`).
- **1920s Prohibition America (`region_prohibicia`):** Nocturnal slate riverfront, illuminated golden bridge arches, Art Deco skyscraper skyline with warm window lights (`MultiMeshInstance3D`), industrial smokestack docks (`idx 6–7`), and Palm Island Boss mansion (**`151` draw calls**).

---

## 2. Direct Landmark Interaction (Zero Generic Circular Pins)

Inspecting `scripts/ui/regional_map_25d.gd` and `scripts/ui/pirate_ocean_map_3d.gd` plus rendered screenshots confirms:

1. **No Generic Circular Pin Buttons:** `_pin_rings` / generic circle panels remain hidden (`ring.visible = false`), and hitboxes use frameless transparent buttons centered directly over projected 3D landmark coordinates (`get_landmark_screen_pos`).
2. **Direct Landmark Actions:** Clicking an unlocked landmark calls `activate_landmark(idx)`, which immediately selects and emits `encounter_requested` (or `battle_requested`). Clicking a locked landmark selects it on the detail card without falsely launching battle (`PASS` verified on all 5 maps in `verify_campaign_overhaul.gd` checks `[163..194]`).
3. **World-Integrated State & Nameplate Anti-Overlap:** Landmarks display subtle ground selection rings, flag states, beacon emissive states, and translucent locked veils directly on the 3D diorama. Restrained 2D nameplates appear **only** on hovered, selected, or Boss landmarks.
   - *Visual catch & fix in `region_prohibicia`:* On `1366×768_region_prohibicia.png`, landmark 10's Boss badge partially collided behind `_info_panel`; adding `Rect2` intersection avoidance in `_layout_pins()` (`scripts/ui/regional_map_25d.gd:881`) shifts obstructed badges cleanly above `_info_panel` (visually verified in updated PNG).
4. **Keyboard / Controller Navigation:** `_unhandled_input` supports `ui_right`/`ui_down` (next), `ui_left`/`ui_up` (previous), `ui_accept` (activate selected landmark), and `ui_cancel` (back to global atlas), verified headless across all 5 regional map implementations.

---

## 3. Dual-Resolution Visual Verification Inventory

| Resolution | Captured PNGs Inspected via `read_file` | Result |
|---|---|---|
| `1366×768` (True Windowed Viewport) | [`1366x768_region_stredovek.png`](../../docs/art_review/assets/pre_merge/1366x768_region_stredovek.png), [`1366x768_region_antika.png`](../../docs/art_review/assets/pre_merge/1366x768_region_antika.png), [`1366x768_region_rim.png`](../../docs/art_review/assets/pre_merge/1366x768_region_rim.png), [`1366x768_region_objavy.png`](../../docs/art_review/assets/pre_merge/1366x768_region_objavy.png), [`1366x768_region_prohibicia.png`](../../docs/art_review/assets/pre_merge/1366x768_region_prohibicia.png), [`1366x768_battle_live_ux.png`](../../docs/art_review/assets/pre_merge/1366x768_battle_live_ux.png) | All `151–186` map dc; `0` HUD/badge collisions; live `GameplayVisualGrammar` verified at `809` battle dc |
| `1920×1080` (True Windowed Viewport) | [`1920x1080_region_stredovek.png`](../../docs/art_review/assets/pre_merge/1920x1080_region_stredovek.png) + full `1920×1080` metrics in `gpu_dual_res_metrics.json` | Identical crisp framing (`151–186` dc, `451.8–481.1 MB` VRAM) |

*Remaining for Human Playtest:* Live foreground mouse hover/click feel and visual sign-off on desert albedo contrast (`antika`) and nocturnal contrast (`prohibicia`).
