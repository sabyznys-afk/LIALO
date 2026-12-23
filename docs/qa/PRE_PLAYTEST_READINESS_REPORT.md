# LIALO — Pre-Playtest Stabilization & Release Readiness Report

> **Date:** 2026-12-23  
> **Branch:** `feat/ch1-bw-motion-comics` (`main` untouched at `ef255ea094ab0b345efd5449eb02efbba21e6c28`)  
> **Verified Build Source Commit:** `f193d98f8f0e9aa0999bd1c058df0031d9148671` (`f193d98`)  
> **Engine & Renderer:** Godot `4.7.2.stable` • `GL Compatibility` (`OpenGL 3.3`) • Windows x64  
> **Companion Documents:** [`EXTERNAL_PLAYTEST_PACKAGE.md`](EXTERNAL_PLAYTEST_PACKAGE.md) • [`ANTI_REGRESSION_AND_TECH_DEBT.md`](../development/ANTI_REGRESSION_AND_TECH_DEBT.md) • [`pre_playtest_summary.json`](../../reports/pre_playtest_qa/pre_playtest_summary.json)

---

## Playtest Readiness Verdict: **`CONDITIONALLY READY`** *(for controlled external playtesting)*

All technical reproducibility, clean-clone export, PCK integrity, startup UID/manifest, audio layout, Demo campaign-access, and 13/13 automated QA gates **PASS** with zero startup errors (`STDERR_LINES=0`). The verdict is strictly **`CONDITIONALLY READY`** (rather than unconditional release) because:
1. **Live human external playtesting has not yet been performed** on this build (`f193d98`).
2. **GPU/driver coverage is limited to NVIDIA GeForce RTX 4060** (`OpenGL 3.3.0 NVIDIA 610.88`); integrated Intel/AMD GPUs, low-end laptops, and older drivers are **untested**.
3. **Executables are unsigned** (Windows SmartScreen warning expected on clean machines).

### Direct Answer: Can a fresh user download `LIALO_Demo.exe`, launch it on a clean Windows PC, enter Ukraine, Egypt and Rome, play a complete duel, and exit without a critical technical failure?
**YES — on a Windows 10/11 x64 PC with OpenGL 3.3 drivers (after clicking past SmartScreen if prompted), with the evidence caveats above.** Every technical link in that chain was proven in isolated runs: clean-clone reproducible build (`dirty=false`), zero missing runtime assets, zero `Unrecognized UID` / stderr errors, active 5-bus audio layout + Master limiter, fresh-profile Demo access to `pravek_ua`, `antika`, and `rim` without save mutation, real duel mechanics verified (`BattleTable3D`), and clean exit. Human playtesting and non-NVIDIA GPU testing remain the final confirmation gate.

---

## 1. Git State & Backup Safety

- **Stabilization Commits (pushed to `origin/feat/ch1-bw-motion-comics`):**
  - `8fa646a` — `build(release): automate live build manifest generation and verified PCK export pipeline`
  - `45723f2` — `fix(packaging): exclude reports/dist/tmp from Desktop PCK and refresh build manifest`
  - `f193d98` — `test(qa): add pre-playtest gameplay regression verifier, automated 13-suite QA gate & anti-regression workflow`
- **Preserved Backup Branches:** `backup/pre-campaign-merge-600325c`, `backup/pre-phase7-4aa28b9`, `backup/pre-phase8-b1-90eb033`, `backup/pre-phase8-batch-a-5d275a6`, `backup/pre-stabilization-03e3e0a`.
- **`main` Branch:** Strictly untouched at `ef255ea094ab0b345efd5449eb02efbba21e6c28` (zero pushes/merges into `main`).
- **Pre-existing Local `graphify-out/` Changes:** All **9** modified files preserved untouched (never staged/reverted).

---

## 2. Untracked File Dependency Classification (1,826 Local Files)

| Bucket | Count / Contents | Runtime Required? | Clean-Clone Proof |
|---|---|---|---|
| **1. Required runtime source assets missing from Git** | **`0` files** | N/A | Clean clone imported `2,769` assets, ran `5/5` suites & exported working Demo EXE with zero errors |
| **2. Regeneratable GLB-embedded extracted textures** | `9` files: `rim_caesar_Image_{0,1}.webp`, `rim_centurion_Image_{0,1}.webp`, `prv_river_timber_bridge_pravek_bridge_timber_albedo.png`, `prv_hearth_circle_shrine_pravek_bridge_timber_albedo.png`, `globe_landmark_giza_krea3d_{diffuse,normal,orm}.jpg` | Auto-extracted | All 9 verified embedded (`uri=None`, `bufferView` present) inside tracked `.glb`s; **9/9 auto-recreated** in clean clone `--import` |
| **3. Regeneratable Godot sidecars & caches** | `1,210` `.import`, `122` `.uid`, `1` `.tmp`, `7` `graphify-out/` cache files, `1` `.tmp_mobile_test_profile/` | Generated locally | Regenerated cleanly on fresh import |
| **4. Development-only / informational scripts** | `scripts/core/steam_service.gd`, `tools/verify_steam_service.gd`, `tools/.cache_ne/` (`3` GeoJSON files) | **No** | Only referenced by informational check `tools/verify_feature_usage_audit.gd:85`; clean clone passes all suites without them |
| **5. Local art backups & raw sources** | `art_src/` (`315` files), `assets/story/source/` (`92` files), `assets/video/lialo_loading_compass_1080p.ogv` (`0` refs) | **No** | Excluded from exports |
| **6. Historical QA outputs & exported EXEs** | `docs/` (`867`), `reports/` (`147`), `dist/` (`10`, incl. legacy EXEs) | **No** | Excluded from both Demo & Desktop PCKs |

---

## 3. Packaging, Build Manifest & Startup UID Fixes

### 3.1 Stale Build Manifest (`a8dae19` → `f193d98`)
- **Problem:** Prior Phase 8 EXEs embedded stale `assets/meta/build_manifest.json` (`a8dae19`, 2026-12-21) because `tools/generate_build_manifest.py` had hardcoded defaults and wasn't run automatically before exports.
- **Fix:** Upgraded `tools/generate_build_manifest.py` (`--target/--version/--config/--output/--repo`, honest `dirty` + `dirty_source`) and built `tools/export_release_verified.py` to regenerate the manifest from live `HEAD`, run `--import`, export, verify the embedded PCK v4 directly, smoke-launch for 10s with an isolated profile, and assert the printed `LIALO BUILD` banner matches `HEAD`.
- **Minor Follow-up Logged (`TD-09`):** Sequential 2nd export in the same tree hits a `.strip()` leading-space quirk on `" M assets/meta/build_manifest.json"`; clean-clone `LIALO_Demo.exe` (first export) is cleanly `dirty=false`, `dirty_source=false`.

### 3.2 Demo Startup UID Warning (`Unrecognized UID: "uid://chbn04tbyrjgf"`)
- **Root Cause:** Godot 4 base-34 decoded `chbn04tbyrjgf` = `5267063168966699357` = **`res://default_bus_layout.tres`**. Godot converts `project.godot`'s `audio/buses/default_bus_layout` to `uid://chbn04tbyrjgf` inside `project.binary`. The prior `LIALO_Demo.exe`'s `.godot/uid_cache.bin` (`2,082` entries) omitted it, causing `AudioServer` to fail resolving the 5-bus layout + Master `AudioEffectLimiter` on Demo startup.
- **Fix & Verification:** `export_release_verified.py` now runs `--headless --import` before exporting AND programmatically decodes every `uid://` in `project.binary` against `.godot/uid_cache.bin` inside the exported PCK.
  - Demo `.godot/uid_cache.bin`: `2,083` entries (includes `5267063168966699357 -> res://default_bus_layout.tres`).
  - Demo & Desktop 10s isolated smoke launches: **`STDERR_LINES=0`**.
  - Audio layout verified in `verify_pre_playtest_gameplay.gd`: all **5** buses (`Master`, `Music`, `SFX`, `Ambience`, `UI`) + enabled Master `AudioEffectLimiter`.

### 3.3 Desktop PCK Bloat Removal
- `export_presets.cfg` `[preset.0]` (`Windows Desktop`) previously lacked `dist/*, reports/*, tmp/*, assets/story/source/*` in `exclude_filter`, packing 152 report screenshots (~216 MB bloat).
- Fixed in `45723f2`; `LIALO.exe` shrank from `1,071,619,576 B` to **`855,264,904 B`** (`reports_entries=0`, `4,137` PCK files).

---

## 4. Isolated Clean-Clone Reproducibility Proof (`D:\_lialo_clean_clone_verify`)

- **Checkout Commit:** `f193d98f8f0e9aa0999bd1c058df0031d9148671` (`git status --short` empty, no `.godot/`, no `steam_service.gd`, none of the 9 extracted GLB textures present).
- **Import:** `Godot --headless --import` → **`IMPORT_EXIT_CODE=0`** (`2,769` assets).
- **Auto-extracted GLB textures:** **`9/9`** present (`MISSING=`).
- **Clean-clone Test Suites:** **`5/5 PASS`** (`verify_ci_headless`, `verify_phase8_p0_batch1` `30/30`, `verify_phase8_batch_a` `21/21`, `verify_pre_playtest_gameplay` `39/39`, `verify_i18n.py --require-all-10` `10/10` locales / `3,849` EN keys).
- **Clean-clone Exports:**
  - **`LIALO_Demo.exe`** (`dist/demo/LIALO_Demo.exe`): `59.89s`, `855,264,952 B`, `4,137` PCK files, `reports_entries=0`, `dirty=false`, `dirty_source=false`, `STDERR_LINES=0`, banner `LIALO BUILD | f193d98 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY`, SHA-256 **`B9C94A47427124541B236B339D367E526A6B19C849A60BF32FF0F6BA40C268EA`**.
  - **`LIALO.exe`** (`build/windows/v0.5.0/LIALO.exe`): `119.29s`, `855,264,904 B`, `4,137` PCK files, `reports_entries=0`, `STDERR_LINES=0`, SHA-256 **`36BB776CF35CC6C3AE0A160F2673DED08B66491EFDBE0400148F679FEA1DD585`**.

---

## 5. Automated 13-Suite QA Gate & Evidence Matrix

Full machine-readable summary: [`reports/pre_playtest_qa/pre_playtest_summary.json`](../../reports/pre_playtest_qa/pre_playtest_summary.json).

| Suite | Result | Evidence Level | Notable Metrics |
|---|---|---|---|
| `verify_ci_headless` | **PASS** | Automated Headless | 18/18 core scripts compile |
| `verify_phase8_p0_batch1` | **PASS** | Automated Headless | `30/30` (`P8-01`, `P8-02`, `P8-03`, `floating_count=0`) |
| `verify_phase8_batch_a` | **PASS** | Headless + **RTX 4060 GPU** | `21/21` (zoom `0.34..0.52`, bridge flush, log table, basalt roads) |
| `verify_pre_playtest_gameplay` | **PASS** | Automated Headless | `39/39` (5-bus audio + limiter, Demo/Release access, 6 travel+cancel cycles, resize, duel across all 3 eras, draw/7/Ace/Queen/Power/2-card combo/AI/Victory/Defeat); `11` teardown leaks (`TD-01`) |
| `verify_phase7_living_opponents` | **PASS** | Automated Headless | Living opponents, gaze/ambient, choreographer cancel safety |
| `verify_phase6_stage_b` | **PASS** | Automated Headless | Loading screen, Egypt Demo unlock, zoom caps, comic loops |
| `verify_phase6_stage_c` | **PASS** | Automated Headless | Prehistoric/Rome world improvements |
| `verify_phase6_stage_d` | **PASS** | Automated Headless | Era tables, animations, campfire/odor FX |
| `verify_campaign_overhaul` | **PASS** | Automated Headless | Campaign overhaul; `175` teardown leaks (`TD-01`) |
| `verify_egypt_rome_campaigns` | **PASS** | Automated Headless | Egypt & Rome campaign integrity |
| `verify_loading_and_performance_matrix` | **PASS** | Automated Headless | 20-scenario async loading & cache matrix |
| `verify_i18n_all_10` | **PASS** | Automated Python | 10/10 locales, `3,849` EN keys, 100% parity & glyph coverage |
| `verify_toolchain_secret_scan` | **PASS** | Automated Python | Secret scan clean |

**Total: `13/13 PASSED` (`0 FAILED`)** — Human external playtest: **Pending**.

---

## 6. RTX 4060 OpenGL 3.3 Runtime Check & Hardware Caveats

- **Hardware Tested:** NVIDIA GeForce RTX 4060 (`OpenGL API 3.3.0 NVIDIA 610.88 - Compatibility`), `1920×1080`.
- **`verify_phase8_batch_a.gd` on real GPU:** `21/21 PASS` (`exit=0`).
  - **Honest cold vs warm timing:** Completely uncached synchronous cold GPU build of `pravek_ua` (without `WorldResourceManager` async prewarm): `17,891.9 ms` (`Populating steppe & woodland` = `13,160.5 ms` on first GPU upload); **warm cached re-entry: `0.01 ms` (`steps=0`)**. *(In-game Globe→Region uses `WorldResourceManager` async prewarm during travel.)*
  - `RomeViaAppiaRoad`: `6,840` verts, `1024×1024` basalt cobble texture bound.
- **Untested Hardware:** Integrated Intel/AMD GPUs, older drivers, low-end laptops, macOS/Linux (`TD-02`).

---

## 7. Anti-Regression Workflow & Technical Debt

Permanent Rules A–J and the honest Technical Debt Ledger (`TD-01` through `TD-09`) live in [`docs/development/ANTI_REGRESSION_AND_TECH_DEBT.md`](../development/ANTI_REGRESSION_AND_TECH_DEBT.md).
