# LIALO — Phase 8 Batch B Implementation & Exported Demo Report

> **Date:** 2026-12-23  
> **Branch:** `feat/ch1-bw-motion-comics` (`main` untouched at `ef255ea094ab0b345efd5449eb02efbba21e6c28`)  
> **Backup Branch:** `backup/pre-phase8-batch-b-3bbdd9b` (`3bbdd9b`)  
> **Source Commit of Exported Demo:** `9f0024983915d5131a690a719ca63cd3705e95e4` (`9f00249`)  
> **Engine & Renderer:** Godot `4.7.2.stable` • `GL Compatibility` (`OpenGL 3.3`) • `NVIDIA GeForce RTX 4060` (`610.88`)  
> **External Generation Cost:** **`$0`** (100% local Blender 5.3, Python/PIL/NumPy, and existing project assets)

---

## 1. Executive Summary & Commit Sequence

All five **Phase 8 Batch B** visual/world improvements (`P8-26`, `P8-28`, `P8-29`, `P8-31`, `P8-32`), plus the **`TD-09`** build-manifest whitespace fix and an automated Batch B verifier & exported-Demo QA harness, have been implemented, verified across **14/14 automated suites**, verified in a **fresh clean-clone reproducibility check (6/6 suites, 2,769 imports)**, packaged into a **NEW `dist/demo/LIALO_Demo.exe`** (`860,351,368` B, SHA-256 `8AE5C9B0582EB099C379EFAF29B4DBAC5262B205C5EBE937AEEB41C50D844228`, `dirty: false`, `dirty_source: false`, `STDERR_LINES=0`), and visually verified live inside the exported executable (`--qa-batch-b-only --qa-res=1920x1080`).

| Commit | Task | Summary |
|---|---|---|
| `d8e6f99` | `TD-09` | Fixed `_git()` in `tools/generate_build_manifest.py` to use `rstrip("\r\n")` so `git status --porcelain` preserves the leading space on line 1. |
| `6a78464` | `P8-26` | Added grounded distinct `UniqueBldg_Curated_ShamanDomeLodge` (`prv_shaman_dome_lodge.glb`) and diversified `PRV_02`/`PRV_04` vignettes (`prv_pelts_workshop_awning.glb`, `prv_watch_mound_cairn.glb`). |
| `af47fb3` | `P8-28` | Sculpted asymmetric wind-carved Egyptian desert dunes with flat Western Pyramid plinth mask and directional wind-ripple / leeward slip-face shading. |
| `c61f016` | `P8-29` | Rebuilt `opp_antika.glb` locally (`$0`, Blender 5.3 + existing `ramesses_rodin_v25_fast.glb`) as a `23,353`-vert matte woodcut sculpted Pharaoh bust with `1024×1024` PBR textures, limestone plinth, antique bronze belt, pleated linen wrap, and full rig pivots; guarded `TypedArray` eye nodes in `battle_table_3d.gd`. |
| `eae2d66` | `P8-31` | Fixed all 5 audited Imperial Rome buildings (Harbor seawall & inland grounding, Insulae dark windows & sloped canvas awnings, Pantheon tall dome & travertine attic facing the road, Villa shutters & muted terracotta, Aqueduct deep pier footings relocated to open meadow `(17.2, 2.8)`) and muted Roman terracotta/brick/banner palette. |
| `60d529f` | `P8-32` | Generated strictly seamless `1024×1024` `rome_apennine_rock_{albedo,normal}.png` (`$0`), replaced orange `egypt_bedrock_strata` mesas with broad craggy Apennine limestone ridges, boosted rock normal/detail contrast, and softened Tiber gorge cross-hatching. |
| `9f00249` | QA | Added `tools/verify_phase8_batch_b.gd`, `tools/capture_phase8_batch_b_visuals.gd`, opt-in `--qa-batch-b-only` mode in `scripts/core/qa_runtime_driver.gd`, and registered `verify_phase8_batch_b` in `tools/run_pre_playtest_qa_gate.py` (14 suites). |

---

## 2. Exact Files Changed

- **`TD-09`:** `tools/generate_build_manifest.py`
- **`P8-26`:** `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/encounter_location_3d.gd`
- **`P8-28`:** `scripts/world/egypt_campaign_world_builder.gd`, `shaders/egypt_campaign_terrain.gdshader`
- **`P8-29`:** `tools/build_egypt_opponent_bust.py`, `assets/models/opponents/opp_antika.glb`, `scripts/battle/character_rig_3d.gd`, `scripts/battle_table_3d.gd`
- **`P8-31`:** `tools/blender_build_rome_architecture_kit.py`, `assets/models/env_kits/rome/rome_{harbor_port,insulae_market,pantheon_rotunda,tuscan_villa,aqueduct_span}.glb` (restored 3 untouched Rome GLBs), `scripts/ui/regional_env_diorama_25d.gd`, `scripts/world/rome_campaign_world_builder.gd`
- **`P8-32`:** `tools/generate_rome_mountain_textures.py`, `assets/textures/terrain/rome_apennine_rock_{albedo,normal}.png`, `scripts/world/rome_campaign_world_builder.gd`, `shaders/rome_campaign_terrain.gdshader`
- **QA & Verification:** `tools/verify_phase8_batch_b.gd`, `tools/capture_phase8_batch_b_visuals.gd`, `tools/run_pre_playtest_qa_gate.py`, `scripts/core/qa_runtime_driver.gd`

---

## 3. Six-Tier Evidence Matrix (Honest Verification Status)

| Task | Implemented | Compiled | Automated Tests Passed | GPU Runtime Verified (RTX 4060 GL 3.3) | Exported Demo Verified (`9f00249`) | Human Playtest Confirmed |
|---|---|---|---|---|---|---|
| **`TD-09`** Manifest `.strip()` fix | YES (`d8e6f99`) | YES | YES (clean-clone export) | N/A | **YES** (`dirty=false`, `dirty_source=false`) | **PENDING** |
| **`P8-26`** Ukraine building variation | YES (`6a78464`) | YES | YES (`p0_batch1` 30/30, `batch_b` 24/24, `floating=0`) | **YES** (`after_pravek_settlement_*.png`) | **YES** (`demo_pravek_map.png`, PCK verified) | **PENDING** |
| **`P8-28`** Egypt desert dunes | YES (`af47fb3`) | YES | YES (`egypt_rome` 231/0, `batch_b` 24/24) | **YES** (`after_egypt_dunes_*.png`) | **YES** (`demo_egypt_map.png`, PCK verified) | **PENDING** |
| **`P8-29`** Egypt 3D opponent (`opp_antika.glb`) | YES (`c61f016`) | YES | YES (`phase7` 32/32, `batch_b` 24/24) | **YES** (`after_egypt_vs_pravek_opponents.png`, `after_egypt_battle_arena_opp.png`) | **YES** (`demo_egypt_duel.png`, `fallback=false`) | **PENDING** |
| **`P8-31`** Imperial Rome 5 building fixes | YES (`eae2d66`) | YES | YES (`egypt_rome` 231/0, `batch_a` 21/21, `batch_b` 24/24) | **YES** (`after_rome_{harbor_insulae,pantheon_villa,thermae_aqueduct}.png`) | **YES** (`demo_rome_map.png`, `demo_rome_buildings.png`) | **PENDING** |
| **`P8-32`** Northern Roman Apennine mountains | YES (`60d529f`) | YES | YES (`egypt_rome` 231/0, `batch_b` 24/24) | **YES** (`after_rome_north_mountains.png`) | **YES** (`demo_rome_map.png`, PCK verified) | **PENDING** |

---

## 4. Before / After & Exported-Demo Screenshot Index

All screenshots captured on `NVIDIA GeForce RTX 4060` (`OpenGL 3.3.0 NVIDIA 610.88`, `GL Compatibility`):

- **Baselines (`docs/reports/phase8_screenshots/batch_b/before_*.png`):**
  - `before_pravek_settlement_overview.png`, `before_pravek_settlement_close.png`
  - `before_egypt_dunes_overview.png`, `before_egypt_dunes_west.png`
  - `before_egypt_vs_pravek_opponents.png`, `before_egypt_battle_arena_opp.png`
  - `before_rome_north_mountains.png`, `before_rome_harbor_insulae.png`, `before_rome_pantheon_villa.png`, `before_rome_thermae_aqueduct.png`
- **After Implementation (`docs/reports/phase8_screenshots/batch_b/after_*.png`):**
  - `after_pravek_settlement_overview.png`, `after_pravek_settlement_close.png`
  - `after_egypt_dunes_overview.png`, `after_egypt_dunes_west.png`
  - `after_egypt_vs_pravek_opponents.png`, `after_egypt_battle_arena_opp.png`
  - `after_rome_north_mountains.png`, `after_rome_harbor_insulae.png`, `after_rome_pantheon_villa.png`, `after_rome_thermae_aqueduct.png`
- **Live Exported `LIALO_Demo.exe` (`1920×1080`, `docs/reports/phase8_screenshots/batch_b/exported_demo/`):**
  - `demo_globe.png` — Fresh Demo profile shows `pravek_ua`, `antika`, `rim` unlocked (`globe_pins_enabled` all `true`)
  - `demo_pravek_map.png` — Distinct grounded `ShamanDomeLodge` in settlement, flush bridge, controlled zoom
  - `demo_egypt_map.png` — Sweeping wind-carved dunes, wind ripples, flat Western Pyramid plinth, oasis/Nile intact
  - `demo_egypt_duel.png` — Matte woodcut sculpted Pharaoh bust (`opp_antika.glb`, `fallback=false`) in Sandstone Temple Sanctum
  - `demo_rome_map.png` — Broad limestone Apennine mountains (zero orange mesas), Via Appia cobbles, Aqueduct clear of road
  - `demo_rome_buildings.png` — Harbor grounded inland, dark recessed Insulae windows & sloped canvas awnings, Pantheon portico facing road, shuttered Villa & muted terracotta
  - `qa_runtime_results.json` — `status: "PASS"`, `save_isolation_ok: true`, `dev_unlock_active: false`, `errors: []`, `STDERR_LINES=0`

---

## 5. Automated QA Gate & Clean-Clone Verification

- **14-Suite QA Gate (`tools/run_pre_playtest_qa_gate.py`):** **14/14 PASS (0 FAILED)** — summary JSON: `reports/pre_playtest_qa/pre_playtest_summary.json`
  - Includes `verify_phase8_batch_b.gd` (**24 passed, 0 failed**), `verify_phase8_p0_batch1.gd` (**30/30**), `verify_phase8_batch_a.gd` (**21/21**), `verify_phase7_living_opponents.gd` (**32/32**, 0 errors), `verify_egypt_rome_campaigns.gd` (**231/0**), `verify_pre_playtest_gameplay.gd` (**39/39**), `verify_i18n.py --require-all-10` (**0 errors, 100% coverage**), `verify_toolchain.py --secret-scan` (**PASS**), and all Phase 6 / campaign / loading suites.
- **Clean-Clone Reproducibility (`D:\_lialo_batch_b_clean`, `9f00249`):**
  - `Godot --headless --import`: **`CLEAN_IMPORT_RC=0`** (`2,769` assets imported from zero cache)
  - Core suites (`verify_ci_headless`, `verify_phase8_batch_b`, `verify_phase8_p0_batch1`, `verify_egypt_rome_campaigns`, `verify_pre_playtest_gameplay`, `verify_i18n --require-all-10`): **`CLEAN_TOTAL_FAILED=0`**

---

## 6. Exported Demo Provenance

- **Executable:** `dist/demo/LIALO_Demo.exe`
- **Source Commit:** `9f0024983915d5131a690a719ca63cd3705e95e4` (`feat/ch1-bw-motion-comics`)
- **Size:** `860,351,368` bytes (`820.50 MB`)
- **SHA-256:** `8AE5C9B0582EB099C379EFAF29B4DBAC5262B205C5EBE937AEEB41C50D844228`
- **Receipt:** `reports/pre_playtest_qa/batch_b_demo_receipt.json`
- **Embedded Manifest:** `dirty: false`, `dirty_source: false`, `build_target: "demo"`, `game_version: "0.5.0-demo-phase8"`, `engine: "Godot 4.7.2.stable"`, `renderer: "GL_COMPATIBILITY"`
- **Embedded PCK v4:** `4,143` files, `reports_entries: 0`, `unresolved_project_uids: []`, `missing_required_entries: []`, **13/13** Batch B payloads confirmed (`default_bus_layout.tres` exported remapped as `.tres.remap`/`.res`)
- **10s Isolated Smoke Launch:** `alive=True`, `banner_ok=True`, `stderr_lines=0` (`LIALO BUILD | 9f00249 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY`)

---

## 7. Remaining Limitations & Scope Boundaries

- **Human playtest pending:** None of the Batch B changes are marked human-tested yet.
- **Legacy opponent script:** `tools/verify_era_opponents.gd` (not part of the 14-suite QA gate) still asserts legacy primitive node names (`EgyptMuscularTorso`, `UsekhCollarTier_0`, etc.) from the old primitive `opp_antika.glb` and was intentionally not faked.
- **Hardware coverage:** Verified on RTX 4060 (`OpenGL 3.3.0 NVIDIA 610.88`) only; integrated Intel/AMD GPUs remain untested (`TD-02`).
- **Pre-existing teardown warnings:** Headless exit leak warnings persist in `verify_campaign_overhaul` (`175`) and `verify_pre_playtest_gameplay` (`11`) (`TD-01`); `verify_egypt_rome_campaigns.gd` also logged a transient headless `DummyTexture` race in `world_resource_manager.gd:1062` (passed `231/0`).
- **Desktop reference EXE:** `build/windows/v0.5.0/LIALO.exe` remains at `f193d98`; only `dist/demo/LIALO_Demo.exe` was rebuilt for Batch B delivery.
- **Untouched scope (per instructions):** Batch C (`P8-22` character-free comic rework, `P8-33` 5× Roman map expansion) and flagship Power-Card cinematics (`P8-04`/`P8-07`) were **not** started.
- **Preserved local state:** `main` remains untouched at `ef255ea`; all 9 pre-existing modified `graphify-out/` files and all 6 backup branches remain strictly preserved.
