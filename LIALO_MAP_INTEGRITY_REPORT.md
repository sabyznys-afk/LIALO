# LIALO — Map-Wide Geometry & Visual Integrity Report

**Scope:** Prehistoric Ukraine (`pravek_ua`), Ancient Egypt (`antika`), Imperial Rome (`rim`)  
**Branch:** `fix/tester-feedback-map-and-transition`  
**Inspection Method:** Automated geometry audit (`verify_tester_feedback_fixes.gd`, `audit_maps_probe.gd`) + OpenGL 3.3 RTX 4060 live captures (`1366×768` & `1920×1080`) read directly via `read_file`.

---

## 1. Prehistoric Ukraine (`pravek_ua`)

| Check | Result | Evidence |
|---|---|---|
| Bridge-to-road seam (West & East) | **PASS** — dirt overlaps planks `-0.159 m` (left) and `-0.234 m` (right); zero grass gap | `after_01_prv_bridge.png`, `verify_tester_feedback_fixes.gd` |
| Waterfall, plunge pool & river exit | **PRESERVED & CLEAN** — crisp foaming cascade, continuous river off-screen SE | `after_01_prv_bridge.png`, `after_02b_prv_village_overview.png` |
| Unique buildings placement & grounding | **PASS** — 12 unique buildings placed *before* flora; ≥ `2.35 m` off road | `after_02b_prv_village_overview.png` |
| Trees intersecting buildings | **PASS** — `0` tree trunk hits inside any building clearance radius (`radius + 1.95 m`) | `verify_tester_feedback_fixes.gd` (`hits=0`) |
| `prv_bone_totem_shelter.glb` readability | **IMPROVED** — `no_batch=true` + warm aged-ivory bone tint (`Color(0.56, 0.48, 0.36)`) prevents stark white glitch appearance | `verify_tester_feedback_fixes.gd` (`tinted=true`), `after_02_prv_objects.png` |
| Ambient wildlife & distant mammoth | **PASS** — sculpted GLB birds (`GLTFDocument` fallback), mammoth relocated onto flat steppe (`x=-12..36, z=-16.5`) away from waterfall cliff | `after_02_prv_objects.png` |

---

## 2. Ancient Egypt (`antika`)

| Check | Result | Evidence |
|---|---|---|
| Outer map border containment (N/S/E/W) | **PASS** — `clips=0` across zooms `0.14, 0.22, 0.35, 0.52`; south cliffs pushed to `z=148..218`, camera clamped inside `[-134,134] × [-84,132]` | `after_03_egypt_south_border.png`, `after_04_egypt_south_unzoom.png`, `after_10_egypt_sw_1080p.png` |
| Encounter pin reachability | **PASS** — `10/10` encounter pins reachable inside `zoom=0.52` pan bounds (`unreachable=0`) | `verify_tester_feedback_fixes.gd` |
| Nile river continuity & boats | **INTACT** — continuous S-curved Nile with flowing boats & green riparian banks | `after_05_egypt_nile_oasis.png` |
| Oases & palm clusters | **INTACT** — pools nested cleanly in depressions, surrounded by grounded palms | `after_03_egypt_south_border.png`, `after_05_egypt_nile_oasis.png` |
| Soaring wildlife | **IMPROVED** — upgraded from primitive box birds to sculpted GLB hawks (`prv_steppe_hawk.glb`) | `campaign_ambient_wildlife.gd` |

---

## 3. Imperial Rome (`rim`)

| Check | Result | Evidence |
|---|---|---|
| Via Appia basalt road continuity | **PASS** — `0` terrain penetrations (`max=0.000 m`) against exact rendered `216×152` triangle mesh | `verify_tester_feedback_fixes.gd`, `after_06_rome_castrum_road.png` |
| Hillside road skirt shading | **IMPROVED** — darkened outer skirt vertices (`0.46, 0.44, 0.40`) prevent bright white wall flashes | `after_06_rome_castrum_road.png` |
| Tiber stone bridge & river crossing | **PASS** — continuous arched stone deck & abutments join Via Appia smoothly | `after_07_rome_colosseum.png` |
| Ambient birds | **PASS** — sculpted GLB birds (`box=0`), eliminating white blocky T-birds seen in `image7.png` | `after_07_rome_colosseum.png`, `verify_tester_feedback_fixes.gd` |

### All 9 Roman Landmarks — Final Measured Clearance to Via Appia

| Landmark | World Position `(x, y, z)` | Scale | Dist. to Road | Status |
|---|---|---:|---:|---|
| `rome_harbor_port` | `(-73.34, 0.85, 4.92)` | `1.24` | `8.22 m` | Clear & grounded (`after_09`) |
| `rome_insulae_market` | `(-65.29, 0.90, 9.39)` | `1.08` | `7.40 m` | Relocated west & clear (`after_09`) |
| `rome_tuscan_villa` | `(-41.59, 1.10, 12.07)` | `1.14` | `8.22 m` | Clear & grounded (`after_09`) |
| `rome_colosseum_arena` | `(-18.34, 1.21, 18.34)` | `1.32` | `7.71 m` | Clear & grounded (`after_07`) |
| `rome_aqueduct_span` | `(38.46, 0.77, 6.26)` | `1.18` | `15.78 m` | Clear & grounded (`after_08`) |
| `rome_castrum_fort` | `(46.06, 1.04, -20.57)` | `1.18` | `6.98 m` | Relocated south & clear (`after_06`) |
| `rome_capitoline_temple` | `(77.37, 3.57, 4.02)` | `1.30` | `7.04 m` | Clear & grounded |
| `rome_pantheon_rotunda` | `(-39.80, 1.34, -12.97)` | `1.14` | `8.14 m` | Clear & grounded (`after_09`) |
| `rome_thermae_baths` | `(23.70, 0.94, 12.52)` | `1.14` | `6.65 m` | Clear & grounded (`after_08`) |

---

## 4. Open Notes for Future Polish (Non-Blocking)

- Prehistoric Ukraine `prv_bone_totem_shelter.glb` local `AABB.position.y = +0.937` is compensated during placement (`min_corner_y - b_aabb.position.y * sc - 0.08`), keeping it seated cleanly on terrain; re-authoring its Blender origin to `y = 0` is optional cleanup for Phase E.
- The Via Appia curve north of `rome_castrum_fort` bridges a steep Rubicon slope via a darkened embankment skirt; sculpting the underlying terrain mesh up to meet the curve would further soften that silhouette in a future terrain polish pass.
- Legacy `tools/verify_egypt_rome_campaigns.gd` references renamed flat paths under `res://assets/models/env_kits/env_*.glb` and should be updated separately to point to `env_kits/egypt/*` and `env_kits/rome/*`.
