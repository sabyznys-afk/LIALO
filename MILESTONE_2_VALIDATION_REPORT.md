# LIALO — Milestone 2 Validation Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Tester Branch Untouched:** `fix/tester-feedback-map-and-transition` (`7f78dfb`) and `main` / `build/windows/v0.4.*` untouched.  
**Date:** 2026-12-29

---

## 1. Evidence Classification Matrix

| Area | Implemented | Automated Headless Tested | Visually Inspected (Live OpenGL 3.3) | Performance Measured | Human Tested | Notes |
|---|---|---|---|---|---|---|
| 12 bespoke Krea-3D PBR character busts | Yes | Yes (`204/204` parity) | Yes (all 12 in real arenas) | Yes (`-18.7%` to `-29.8%` dc) | Pending | Zero active campaigns use 0-texture legacy primitives |
| Pale-bust exposure calibration (`astrid`, `hypatia`) | Yes | Yes (`204/204` parity) | Yes (`*_fixed.png`, crisp sculpt) | N/A (material tweak) | Pending | `pbr_albedo_tint` + `pbr_roughness_min` |
| Opponent routing fix (`_resolve_opponent_character_25d_id`) | Yes | Yes (`76/76` arenas, `fallback=false`) | Yes (all 13 eras) | N/A | Pending | Previously defaulted 7 eras to `stredovek_bohus` |
| 13/13 bespoke 3D battle arenas (`<= 8` lights) | Yes | Yes (`76/76` checks) | Yes (all 6 new + active eras) | Yes | Pending | `usa_2027` uses canonical ~2.8m Observatory-Temple console |
| Living Table 2.0 (13×4 + `act_vi` = 54 props) | Yes | Yes (`204/204` + `127/127`) | Yes (Tier 0 vs Tier 3 + all 13 eras) | Yes (`orphans=16` flat) | Pending | `opp_sword_root` & `tavern_mug_root` hidden off-medieval |
| Vikings fjord regional diorama textures | Yes | Yes (`127/127`) | Yes (`vikings_fjord_diorama.png`) | Yes (`180 FPS`) | Pending | Textured stone/wood & timber bridge; flat water/bright snowcaps noted for M3 |
| 10-language localization & secret hygiene | Yes | Yes (`3849` keys, `0` leaks) | N/A | N/A | Pending | All 10 locales 100% parity |
| Desktop EXE `.pck` export w/ new `.glb`/`.png` | **No** | **Unverified** | N/A | N/A | **No** | **Caveat:** run Godot `--import` before future `.pck` export |

---

## 2. Automated Verification Suites Passed (`RC=0`)

| Suite | Result |
|---|---|
| `tools/verify_milestone2_parity.gd` | **PASS — 204 / 204 checks** |
| `tools/verify_major_expansion.gd` | **PASS — 127 / 127 checks** |
| `tools/verify_phase5_battle_arenas.gd` | **PASS — 76 / 76 checks** (13/13 arenas, `<= 8` lights, `fallback=false` for all 13) |
| `tools/verify_phase7_living_opponents.gd` | **PASS — 32 passed, 0 failed** |
| `tools/verify_tester_feedback_fixes.gd` | **PASS — 15 passed, 0 failed** |
| `tools/verify_campaign_progression_e2e.gd` | **PASS — 31 passed, 0 failed** |
| `tools/verify_campaign_encounters.gd` | **PASS — 695 passed, 0 failed** (50 encounters) |
| `tools/verify_phase2_gameplay.gd` | **PASS — 54 passed, 0 failed** |
| `tools/verify_save_migration.gd` | **PASS — 12 passed, 0 failed** |
| `tools/verify_ci_headless.gd` | **PASS — 18 core scripts compiled** |
| `tools/verify_i18n.py --require-all-10` | **PASS — 3,849 EN keys, 100% parity across 10 locales** |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | **PASS — 0 leaked credentials** |

*Note:* Pre-existing `7f78dfb` baseline script `tools/verify_egypt_rome_campaigns.gd` references unimported legacy flat `env_kits/env_*.glb` paths and was left unchanged (all `env_kits/egypt/*` and `env_kits/rome/*` assets pass cleanly).

---

## 3. OpenGL 3.3 GPU Performance Comparison (M1 `after_warm.json` vs M2 `m2_high_1080p.json`)

**Hardware:** `i5-12400F` (12 threads), `NVIDIA GeForce RTX 4060`, `OpenGL 3.3.0 NVIDIA 610.88`, `Godot 4.7.2.stable`, Preset: `high`, Target: `1920×1080`.  
**Throttling Status:** **UNTHROTTLED** (`p50 = 5.15–6.95 ms` across every scene; **NO 15 Hz background throttling** — note driver/refresh clusters upper cap near `180 Hz`).

| Scene | M1 Draw Calls | M2 Draw Calls | DC Delta | M1 Prims | M2 Prims | M2 FPS (avg) | M2 p50 / p95 (ms) | M2 VRAM (MB) |
|---|---:|---:|---:|---:|---:|---:|---|---:|
| `Lobby` | — | `198` | — | — | `6,892` | `180.0` | `5.56 / 5.60` | `244.8` |
| `Globe_3D` | — | `361` | — | — | `1,476,804` | `183.8` | `5.55 / 5.61` | `531.8` |
| `Region_vikings` | — | `94` | — | — | `67,592` | `180.0` | `5.56 / 5.58` | `665.4` |
| `Battle_pravek_ua` | — | `397` | — | `204,954` | `170,676` | `138.4` | `6.95 / 10.92` | `821.4` |
| `Battle_antika` | `486` | `443` | **-8.8%** | `473,264` | `438,328` | `182.1` | `5.55 / 5.61` | `817.6` |
| `Battle_rim` | `502` | `457` | **-9.0%** | `476,356` | `442,824` | `181.0` | `5.22 / 6.41` | `864.9` |
| **`Battle_vikings`** | `608` | **`461`** | **-24.2%** | `527,176` | **`453,128`** | **`183.8`** | `5.15 / 6.14` | `832.2` |
| **`Battle_stredovek`** | `611` | **`497`** | **-18.7%** | `517,668` | **`469,072`** | **`178.0`** | `5.16 / 6.45` | `832.8` |
| **`Battle_objavy`** | `620` | **`442`** | **-28.7%** | `512,340` | **`424,898`** | **`179.0`** | `5.43 / 6.08` | `833.3` |
| **`Battle_prohibicia`** | `621` | **`436`** | **-29.8%** | `494,148` | **`416,610`** | **`155.0`** | `5.59 / 11.02` | `833.1` |

- **5-Cycle Rapid Switch Stress:** RAM flat **`319.0–319.2 MB`**, orphans pinned at **`16`**, switch time **`142.3–280.6 ms`** (down from **`707.2–2,088.7 ms`** in M1 `after_warm.json`).
- **Additional `1366×768` Battle Spot-Check (`vikings_astrid_jarl`, Tier 3):** `avg = 6.53 ms`, `p50 = 6.53 ms`, `p95 = 8.48 ms`, `dc = 415`, `prims = 359,480`, `vram = 479.0 MB`.

---

## 4. Visual Inspection Notes & Honest Remaining Caveats
- **Window Capture Resolution Note:** Windowed capture at requested `1920×1080` was clamped by desktop scaling to `1600×900` (`1366×768` shot captured natively at `1366×768`). Every screenshot (`16 + 2 fixed + diorama`) was visually inspected via `read_file`.
- **Interactive Blood Oath Sword (`player_sword_root`):** Kept visible intentionally across eras because it is a clickable pre-Turn-1 wager control; per-era silhouette swaps are queued for M3.
- **Upcoming 6 Campaigns (`inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027`):** Arenas, Living Table 2.0 themes, and champion profiles are PROD/wired; regional 3D maps, 10-stop encounters, and 3 bespoke busts (`pacific_tama`, `england_engineer`, `japan_1945_keeper`) remain for Milestone 3.
- **Vikings Fjord Map Polish:** Flat blue water plane and bright white snowcaps on stave halls noted for M3 polish.
- **`.import` Sidecar Caveat for Future Desktop EXEs:** Unimported new `.glb` / `.png` assets load cleanly at runtime via `GLTFDocument` / `FileAccess` fallback during dev/CI runs, but before building a release Windows `.pck`/`.exe`, run `Godot_v4.7.2-stable_win64_console.exe --headless --import` so all `.import` sidecars are baked cleanly into the export pack.
