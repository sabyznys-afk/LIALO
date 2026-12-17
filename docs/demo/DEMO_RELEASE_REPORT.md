# LIALO — Windows Demo Release Report (Day 3: December 20–23, 2026)

| Field | Value |
|---|---|
| **Build Identifier** | `v0.5.0-demo` |
| **Build Date** | `2026-12-20` (ahead of `2026-12-23` deadline) |
| **Branch** | `feat/ch1-bw-motion-comics` |
| **Engine** | Godot `4.7.2.stable.official` (`GL Compatibility` / OpenGL 3.3) |
| **Export Preset** | `Windows Demo` (`Exportuj_Demo.bat`, `binary_format/embed_pck=true`, `s3tc_bptc=true`) |
| **Executable** | `dist/demo/LIALO_Demo.exe` (`704.07 MB` / `738,271,752 bytes`) |
| **Tester ZIP** | `dist/demo/LIALO_Demo.zip` (`511.07 MB` / `535,893,675 bytes`) |
| **ZIP Contents** | `LIALO_Demo.exe`, `README_DEMO.txt`, `TESTER_GUIDE.md`, `FEEDBACK_FORM.md` |
| **Asset Licensing** | **RESOLVED PER PROJECT OWNER** |

---

## 1. Demo Campaigns & Encounter Totals

| Order | Campaign ID | Name | Encounters | Unlock Rule |
|---:|---|---|---:|---|
| 1 | `pravek_ua` | Prehistoric Ukraine | **3** | Unlocked immediately |
| 2 | `antika` | Ancient Egypt | **10** | Clears after completing Prehistory |
| 3 | `rim` | Imperial Rome | **10** | Clears after completing Egypt |
| **Total** | | **3 Demo Campaigns** | **23** | Legacy Medieval / Piracy / Prohibition hidden & blocked in demo UI |

Progress displays dynamically in `GlobalCampaignAtlas2D`: **`0/3 → 3/3`**, **`0/10 → 10/10`**, **`0/10 → 10/10`**, and global header **`%d/%d Seals • %d/%d`** (`0/3 Seals • 0/23`).

---

## 2. Automated Verification Results (All Isolated via `LIALO_TEST_PROFILE_DIR`)

| Script | Result | Details |
|---|---|---|
| `tools/verify_demo_day3.gd` | **PASS** (`EXIT=0`) | `23 passed, 0 failed` (3 campaigns, exact order, `3+10+10=23`, dynamic denominator, sequential locks, legacy eras blocked, save-isolation guard, comic policy, Atlas API) |
| `tools/verify_demo_day2.gd` | **PASS** (`EXIT=0`) | `23 passed, 0 failed` (real API, UI order, unlocks, `COMICS_ENABLED = true`, save/load round-trip with `LIALO_TEST_PROFILE_DIR` guard) |
| `tools/verify_demo_day1.gd` | **PASS** (`EXIT=0`) | `16 passed, 0 failed` |
| `tools/verify_story_comics.gd` | **PASS** (`EXIT=0`) | `ALL CHECKS PASSED` |
| `tools/verify_campaign_encounters.gd` | **PASS** (`EXIT=0`) | `695 passed, 0 failed` (50 legacy encounters intact) |
| `tools/verify_egypt_rome_campaigns.gd` | **PASS** (`EXIT=0`) | `240 passed, 0 failed` |
| `tools/verify_campaign_overhaul.gd` (baseline) | **PARTIAL** (`EXIT=1`) | `211 passed, 4 failed` (1 outdated expectation on `antika` 2-click contextual card; 3 stale doc baseline checks) |

---

## 3. Standalone Exported EXE Smoke Test (Outside Godot Editor)

- **Extracted from:** `dist/demo/LIALO_Demo.zip` into a clean temporary directory outside the repository.
- **Launch:** `LIALO_Demo.exe --rendering-driver opengl3` with isolated `LIALO_TEST_PROFILE_DIR`, run 15s.
- **Results:**
  - `HAS_EXITED=False`, `RESPONDING=True`, `STDERR_LINES=0`
  - **Working Set RAM:** `411.3 MB`
  - **Private Memory:** `661.2 MB`
  - **GPU Detected:** `NVIDIA GeForce RTX 4060` (`OpenGL API 3.3.0 NVIDIA 610.88 - Compatibility`)
  - **Auto-selected Preset:** `high` (GTX 1060 / mid-range auto-selects `medium`; iGPU auto-selects `low`; 2D UI & cards always remain native resolution)
  - **Save Files Created:** `lialo_profile.cfg`, `lialo_options.cfg`, `lialo_options.cfg.bak`, `lialo_mp_history.json`

---

## 4. Status Honesty Matrix

| Area | Status | Notes |
|---|---|---|
| 3-campaign demo UI scope (`pravek_ua → antika → rim`, `/23` dynamic) | **DONE** | Verified headless & exported |
| `pravek_ua` Atlas API (`get_era_encounters`, `get_encounter`) | **DONE** | Verified (`3` encounters) |
| Sequential unlocking & legacy era blocking | **DONE** | Verified headless |
| Save safety & persistence (`SaveStore`, isolated test guard) | **DONE** | Verified headless & EXE profile creation |
| `COMIC_GLOBAL_OPENING` enabled + white `PLACEHOLDER` panels | **IMPLEMENTED, UNVERIFIED** | Verified via static/API checks; foreground click-through of Skip/Replay queued for human tester |
| Full human foreground playthrough (Prehistory 1–3, Egypt, Rome, deck edits, tutorial) | **IMPLEMENTED, UNVERIFIED** | Needs real human playtest pass before public announcement |
| Physical GTX 1060 / 8 GB RAM benchmark | **UNVERIFIED** | Unavailable on dev machine; RTX 4060 verified (`411 MB` RAM) |
| Windows code signing | **DEFERRED** | Binary unsigned (SmartScreen warning documented in `TESTER_GUIDE.md`) |
| Voice acting / additional finished motion comics | **DEFERRED** | Post-demo milestone |
| Multiplayer features | **DEFERRED** | Existing code preserved; singleplayer priority |

---

## 5. Known Limitations & Outstanding Items
- **Binary is unsigned** (Windows SmartScreen *Unknown publisher* prompt expected).
- **Physical GTX 1060 / low-end FPS** has not yet been measured on real hardware — feedback form explicitly asks external testers to share GPU/RAM/FPS observations.
- **Full human foreground playthrough** across all 23 encounters, interactive tutorial walkthrough, and live opening comic Skip/Replay click check should be run by the 5–10 external testers (or project owner) before any public release.
- **Asset Licensing:** `RESOLVED PER PROJECT OWNER`.
