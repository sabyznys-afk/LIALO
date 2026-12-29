# LIALO — Expansion Validation Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Tester Branch Safety:** `origin/fix/tester-feedback-map-and-transition` (`7f78dfbf7520d4c9264b8d0e9616b0ffd18ae34b`), `D:\downpour-godot-wt-playtest-telemetry`, `main`, and all `build/windows/v0.4.*` EXEs remain completely untouched.

---

## 1. Evidence Classification Summary

| Layer | Status | Details |
|---|---|---|
| **Automated Headless Suites** | **PASSED** (1 known pre-existing baseline issue noted) | See Section 2 below. |
| **Localization (`--require-all-10`)** | **PASSED** | `3,849` EN keys, `10/10` locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`), `0` errors, `100%` placeholder & glyph parity. |
| **Secret Scan** | **PASSED** | `verify_toolchain.py --secret-scan`: `0` leaked credentials. |
| **Performance Measured (OpenGL 3.3)** | **MEASURED (Cold & Warm)** | RTX 4060 `1920×1080` `high`; see [`PERFORMANCE_BASELINE_AND_BENCHMARKS.md`](PERFORMANCE_BASELINE_AND_BENCHMARKS.md). |
| **Visually Inspected (Live OpenGL 3.3)** | **INSPECTED & POLISHED** | 11 initial + 3 post-fix GPU stills inspected via `read_file` across Globe, Vikings diorama, all 7 arenas, Tier 3 reaction state, and `1366×768` base viewport. |
| **Human Tested (Real Playtest)** | **UNVERIFIED / PENDING** | No foreground human playthrough of the `vikings` 10-stop campaign or new Living Table animations has been performed yet. |
| **Windows Desktop EXE Export** | **UNVERIFIED** | Not exported this cycle (source work verified on `feat/major-content-expansion`). |

---

## 2. Automated Test Suite Results

| Suite | Result | Notes |
|---|---|---|
| `tools/verify_major_expansion.gd` | **PASS (109/109)** | 13 master-timeline campaigns, Vikings 10-stop DAG, `FJORD_RAID_TIDE`/`RUNESTONE_OATH`, `SPEC_ERA_RUNE`/`SPEC_ERA_IVORY`, `REL_ERA_SUNSTONE`/`REL_ERA_BONE_TOTEM`, 4 Viking chars, legacy save migration (`SAVE_SCHEMA_VERSION=3`), 15 `LivingTableConfig` themes + clearance, `LivingTableDirector` pooling/tiers/events/0 lights, `VikingCampaignWorldBuilder`, 7 arenas + fallback, `MusicDirector`. |
| `tools/verify_phase5_battle_arenas.gd` | **PASS (46/46)** | All 7 bespoke arenas resolve with `used_fallback=false` and **`active lights = 8 <= 8`** after trimming 1 bounce light each from `vikings` & `objavy`. |
| `tools/verify_phase7_living_opponents.gd` | **PASS (32/32)** | Confirmed `CharacterRig3D.batch_static_pivot_meshes()` preserves eyes, brows, jaw, and presenter reactions. |
| `tools/verify_tester_feedback_fixes.gd` | **PASS (15/15)** | Zero regressions across `BUG-01..BUG-06`. |
| `tools/verify_campaign_progression_e2e.gd` | **PASS (31/31)** | Zero regressions including `vikings` inside `ERAS_DATA`. |
| `tools/verify_campaign_encounters.gd` | **PASS (695/695)** | Legacy 5-era core 50-encounter invariants preserved. |
| `tools/verify_phase2_gameplay.gd` | **PASS (54/54)** | AI, scoring, and core rules intact. |
| `tools/verify_save_migration.gd` | **PASS (12/12)** | Atomic telemetry + `Fujira Studios` save migration preserved. |
| `tools/verify_ci_headless.gd` | **PASS** | Core script compile smoke clean. |
| `tools/verify_egypt_rome_campaigns.gd` | **218 PASS, 13 FAIL (pre-existing on `7f78dfb`)** | All 13 failures are unimported legacy flat `assets/models/env_kits/env_*.glb` references in `WorldResourceManager` (`antika`/`rim`); all 13 `env_kits/egypt/*` and 13 `env_kits/rome/*` GLBs pass 100%. Left untouched to avoid mutating legacy streaming. |

---

## 3. Live GPU Visual Inspection Results

All screenshots captured under real OpenGL 3.3 (`NVIDIA GeForce RTX 4060`) and inspected via `read_file`:
- **Passed Clean First Look:**
  - `01_globe_scandinavia_1080p.png` — Sharp 4K borders, rich clouds at `-66.9%` instance count, golden bridges, Vikings pin `#4`.
  - `03_battle_pravek_ua_1080p.png` — Mammoth-bone camp, hearth, Elder Bone-Carver, clear props.
  - `04_battle_antika_1080p.png` — Sandstone temple, lapis felt, Amenhotep, clear props.
  - `05_battle_rim_1080p.png` — Imperial atrium, Crixus, crimson felt, clear props.
  - `07_battle_stredovek_1080p.png` — Karlštejn Gothic chapel, crimson & gold felt, Bohus.
  - `09_battle_prohibicia_1080p.png` — 1929 Art Deco speakeasy walnut vault, emerald baize, banker lamp/chips.
  - `10_battle_vikings_tier3_reaction_1080p.png` & `11_battle_vikings_768p.png` — Tier 3 props + pulse ring clear all HUD and card anchors at both `1600×900`/`1080p` and `1366×768`.
- **Defects Caught & Fixed + Re-Inspected:**
  - `02_region_vikings_1080p.png` → **`02_region_vikings_fixed_1080p.png`**: Stave-halls moved onto dry coastal cliffs outside fjord water; timber bridge extended to full bank-to-bank span with stone abutments; pine foliage tinted dark Nordic spruce.
  - `06_battle_vikings_1080p.png` → **`06_battle_vikings_fixed_1080p.png`**: Darkened fjord twilight backdrop, replaced thick white pillar bars with carved antique ice-blue rune chevrons, muted wall shields.
  - `08_battle_objavy_1080p.png` → **`08_battle_objavy_fixed_1080p.png`**: Darkened stormy Caribbean horizon and aged canvas sails.

---

## 4. Remaining Known Issues / Future Polish Backlog

1. **Vikings 3D Opponent Models:** `vikings` currently falls back to `opp_stredovek.glb` (with Viking rig/motion profiles) until bespoke Norse Jarl/Skald/Berserker GLBs are authored.
2. **Vikings Fjord Terrain Polish:** Procedural fjord terrain still shows faint flat-shaded quad lines and plain grey bridge deck; add smooth vertex normals + wood/stone triplanar shaders in the next art pass.
3. **3 New PNG `.import` Files:** `SPEC_ERA_RUNE.png`, `SPEC_ERA_IVORY.png`, and `era_medallion_vikings.png` need a clean Godot editor import pass before exporting a Windows Desktop `.exe` so they are packed inside the PCK (runtime `FileAccess` / fallback handles them in source runs).
4. **Legacy Flat `env_kits/env_*.glb` Imports:** 13 unimported flat GLBs remain referenced by `WorldResourceManager` (`antika`/`rim`) from base commit `7f78dfb`.
5. **16 Static Orphan Objects in Benchmark Stress Check:** Flat `orphans=16` across all 5 arena-switch cycles (`0` growth per cycle; pre-existing minor exit leak worth cleaning in a future hygiene pass).
6. **Remaining 6 Chapter 1 Campaigns:** `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, and `usa_2027` have masterplan blueprints and `LivingTableConfig` themes ready, awaiting encounter & environment authoring.
