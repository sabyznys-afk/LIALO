# LIALO — Milestone 2 Completion & Validation Report

**Branch:** `feat/major-content-expansion` (`D:\downpour-godot-wt-expansion`)  
**Commits:** `8eb19db` (3 Krea-3D busts), `34cdc6a` (6 regional maps + 60 encounters), `4004a50` (Viking water/snow, Living Table 2.0 crossfades, 13 wager anchors, CI integration)  
**GitHub Actions CI (Live Verified GREEN):** [Run 52518616399](https://github.com/sabyznys-afk/LIALO/actions/runs/52518616399) — `Localization packs + glyph coverage` **PASS (2m6s)**, `Godot import + core headless suites` **PASS (8m45s)**.  
**Tester Branch Untouched:** `fix/tester-feedback-map-and-transition` (`7f78dfb`), `main`, and `build/windows/v0.4.*` untouched.  
**Date:** 2026-12-29

---

## 1. Evidence Classification Matrix

| Area | Implemented | Automated Headless Tested | CI Verified | Visually Inspected (OpenGL 3.3) | Performance Measured | Human Tested |
|---|---|---|---|---|---|---|
| 15 bespoke Krea-3D PBR character busts (ZERO proxies) | Yes | Yes (`270/270` parity) | Yes | Yes (`pacific_tama`, `england_engineer`, `japan_1945_keeper_fixed`) | Yes | Pending |
| 6 regional 3D maps + 60 unique encounters | Yes | Yes (`253/253` expansion) | Yes | Yes (all 6 maps; low-poly procedural style noted) | Yes | Pending |
| Viking fjord depth water & toned snowcaps | Yes | Yes (`253/253`) | Yes | Yes (`f_0095.jpg`, water greatly improved; roofs still bright) | Yes (`507.1 FPS`) | Pending |
| Living Table 2.0 smooth crossfades + timed tests | Yes | Yes (`42/42` non-instant + interrupted) | Yes | Yes (`clip_living_table_morph.mp4`) | Yes (`orphans=16`) | Pending |
| 13 campaign-specific Blood Oath wager anchors | Yes | Yes (`270/270` parity) | Yes | Yes (top-down + forward battle shots) | Yes | Pending |
| Legacy `verify_egypt_rome_campaigns.gd` fixed | Yes | Yes (`218 passed, 0 failed`) | Yes | N/A | N/A | Pending |
| Clean Godot 4.7.2 headless import | Yes | Yes (`IMPORT_P3_EXIT=0`, 3 GLBs in `.godot/imported/`) | Yes | N/A | N/A | Pending |
| Windows Desktop `v0.5.0` EXE + PCK export + 10s smoke | Yes | Yes (`LIALO.exe` 859.76 MB, `LIALO.pck` 755.50 MB, alive at 10s) | N/A | Smoke launch (`OpenGL 3.3`, RTX 4060) | N/A | Pending |
| 10-language localization & secret hygiene | Yes | Yes (`3,849` EN keys × 10, `0` leaks) | Yes | N/A | N/A | Pending |

---

## 2. Automated Verification Suites Passed (`CORE 11/11`, `RC=0`)

- `tools/run_all_verifiers_headless.gd` (**CORE**): **`11 PASS, 0 FAIL, 0 SKIP, 0 TIMEOUT`**
  - `ci-smoke` PASS
  - `tex-cache-regression` PASS
  - `wav-isolation-regression` PASS
  - `audit-closure` PASS
  - `audio-mix` PASS
  - `progression-mp` PASS (fixed stale relic count assertion `13 -> 15`)
  - `milestone2-parity` **PASS — 270 / 270**
  - `major-expansion` **PASS — 253 / 253**
  - `battle-arenas` **PASS — 76 / 76** (13/13 arenas, `<= 8` lights)
  - `living-table-transitions` **PASS — 42 / 42** (real timed `instant=false` + mid-flight interrupted chain)
  - `egypt-rome-campaigns` **PASS — 218 passed, 0 failed** (fixed from 13 stale flat `env_*.glb` failures)
- `tools/verify_i18n.py --require-all-10`: **PASS — 3,849 EN keys × 10 locales**
- `tools/verify_campaign_encounters.gd`: **PASS — 695 passed, 0 failed**
- `tools/verify_campaign_progression_e2e.gd`: **PASS — 37 passed, 0 failed**
- `tools/verify_save_migration.gd`: **PASS (`RC=0`)**

---

## 3. Windows Desktop `v0.5.0` Export & Smoke Test

- `build/windows/v0.5.0/LIALO.exe`: **`901,528,296` bytes (`859.76 MB`)** — `EXPORT_EXE_RC=0`, zero script/parse errors.
- `build/windows/v0.5.0/LIALO.pck`: **`792,199,436` bytes (`755.50 MB`)** — `EXPORT_PCK_RC=0`, zero script/parse errors.
- **10-Second OpenGL 3.3 Smoke Launch** (isolated profile): `SMOKE_ALIVE_AT_10S=True`, `OpenGL API 3.3.0 NVIDIA 610.88`, `GraphicsQuality auto-selected preset: high`, zero crashes or script errors.
  - Honest stderr note: pre-existing legacy `ERROR: Unrecognized UID: "uid://chbn04tbyrjgf"` and `57 ObjectDB instances were leaked at exit` on forced window close.

---

## 4. OpenGL 3.3 1080p High Benchmark (`m2_high_1080p.json` → `m2_final_1080p.json`)

**Hardware:** `i5-12400F` (12 threads), `NVIDIA GeForce RTX 4060`, `OpenGL 3.3.0 NVIDIA 610.88`, `Godot 4.7.2.stable`, Preset: `high`, Target: `1920×1080`.

| Scene | Prev FPS | Final FPS | Prev avg / p95 (ms) | Final avg / p95 (ms) | Prev DC | Final DC | Final VRAM (MB) |
|---|---:|---:|---|---|---:|---:|---:|
| `Lobby` | `180.0` | **`311.3`** | `5.56 / 5.60` | **`3.21 / 4.21`** | `198` | **`160`** | `299.8` |
| `Globe_3D` | `183.8` | `144.7` | `5.44 / 5.61` | `6.91 / 13.66` | `361` | `352` | `576.7` |
| `Region_pravek_ua` | `155.3` | **`389.8`** | `6.44 / 7.27` | **`2.57 / 3.06`** | `330` | `333` | `620.1` |
| `Region_antika` | `180.0` | **`259.2`** | `5.56 / 5.62` | **`3.86 / 4.37`** | `348` | `352` | `653.4` |
| `Region_rim` | `168.8` | **`243.4`** | `5.92 / 5.59` | **`4.11 / 4.51`** | `367` | `367` | `689.2` |
| `Region_vikings` | `180.0` | **`507.1`** | `5.55 / 5.58` | **`1.97 / 2.29`** | `94` | `99` | `693.2` |
| `Battle_pravek_ua` | `138.4` | **`190.5`** | `7.22 / 10.92` | **`5.25 / 6.98`** | `397` | `411` | `865.8` |
| `Battle_antika` | `182.1` | **`198.6`** | `5.49 / 5.61` | **`5.03 / 6.06`** | `443` | `468` | `874.8` |
| `Battle_rim` | `181.0` | `175.9` | `5.52 / 6.41` | `5.68 / 7.80` | `457` | `453` | `921.6` |
| `Battle_vikings` | `183.8` | **`212.6`** | `5.44 / 6.14` | **`4.70 / 6.71`** | `461` | **`455`** | `927.3` |
| `Battle_stredovek` | `178.0` | **`212.0`** | `5.62 / 6.45` | **`4.72 / 5.71`** | `497` | `496` | `927.1` |
| `Battle_objavy` | `179.0` | `176.4` | `5.59 / 6.08` | `5.67 / 7.68` | `442` | `459` | `931.9` |
| `Battle_prohibicia` | `155.0` | **`183.7`** | `6.45 / 11.02` | **`5.45 / 7.41`** | `436` | `439` | `934.9` |

- **5-Cycle Rapid Switch Stress:** **`142.3–280.6 ms` → `56.7–75.1 ms` (~3× faster)**, RAM flat **`342.9–343.3 MB`**, orphans pinned at **`16`**.
- **Honest regressions / deltas noted:** VRAM climbed modestly (`~833 MB → ~935 MB`) due to the 3 new 1024px GLBs and surface crossfade textures remaining warmly cached; `Globe_3D` dipped from `183.8 → 144.7 FPS` (`p95 5.61 → 13.66 ms`, still far above 60 FPS target).

---

## 5. Honest Remaining Caveats
1. **6 Expansion Regional Maps Visual Tier:** `inca`, `samurai`, `pacific`, `england_industrial`, `japan_1945`, `usa_2027` are playable, textured, readable, and `0`-light-budgeted, but use stylized procedural low-poly geometry rather than sculpted Blender kitbash assets like Egypt/Rome.
2. **Vikings Stave-Hall Roof Snow:** Water depth/shoreline gradient is dramatically improved; stave-hall roofs still show slightly bright baked albedo/texture under direct top angles.
3. **Human Foreground Playtesting:** Not yet executed on the newly exported `v0.5.0` build (automated, GPU visual, CI, and smoke tests are complete).
4. **TikTok Music Acquisition Caveats:** TikTok Creative Center `/music` required login and `/trends/hashtag` returned HTTP 500; Pixabay Tracks 04–05 hit `BOT_CHECK_DETECTED` (never bypassed). Videos 04–05 therefore embed first-party LIALO studio scores (`bgm_comic_global_opening.mp3`, `bgm_boss_final.mp3`), and SFX-only CML stems are provided for all 5 videos.
