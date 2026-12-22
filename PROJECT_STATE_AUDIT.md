# LIALO — Project State Audit (`PROJECT_STATE_AUDIT.md`)

> **Audit Date:** 2026-12-23 (Local: `00:50 CET`)  
> **Scope:** Read-only forensic reconciliation of Git state, working tree, implementation status, exported Windows executables, embedded Godot `4.7.2` PCK v4 contents, runtime wiring, and `TO-DO-LIST.md` accuracy.  
> **Code / Asset Changes Made During Audit:** **None** (strictly audit & documentation).  
> **Repository:** `https://github.com/sabyznys-afk/LIALO.git`  
> **Active Branch:** `feat/ch1-bw-motion-comics` (`HEAD` = `aa1ecf4ff41d44e715d10d99828c2977c5b32090`)  
> **Main Branch:** `main` (`ef255ea094ab0b345efd5449eb02efbba21e6c28`, untouched)

---

## 1. Git & Working-Tree Status (Live Verified)

### 1.1 Branch, Remote & Sync State
- **`git fetch origin`:** Completed cleanly.
- **`git status --short --branch`:** `## feat/ch1-bw-motion-comics...origin/feat/ch1-bw-motion-comics`
- **Local HEAD vs Remote HEAD (`feat/ch1-bw-motion-comics`):**
  - Local `HEAD`: `aa1ecf4ff41d44e715d10d99828c2977c5b32090`
  - Remote `origin/feat/ch1-bw-motion-comics`: `aa1ecf4ff41d44e715d10d99828c2977c5b32090`
  - Ahead / Behind: **`0 / 0`** (in exact sync).
- **`main` vs `origin/main`:**
  - Local `main`: `ef255ea094ab0b345efd5449eb02efbba21e6c28`
  - Remote `origin/main`: `ef255ea094ab0b345efd5449eb02efbba21e6c28`
  - Untouched; zero commits pushed to or merged into `main`.
- **`git remote -v`:**
  - `origin  https://sabyznys-afk@github.com/sabyznys-afk/LIALO.git (fetch/push)`
- **Preserved Recoverable Backup Branches:**
  - `backup/pre-phase7-4aa28b9` → `4aa28b9`
  - `backup/pre-phase8-b1-90eb033` → `90eb033`
  - `backup/pre-phase8-batch-a-5d275a6` → `5d275a6`
  - `backup/pre-campaign-merge-600325c` → `600325c`

### 1.2 Staged & Unstaged Tracked Changes
- **`git diff --cached` (staged):** **Empty** (`0` files staged).
- **`git diff` (unstaged tracked):** **Exactly the 9 pre-existing `graphify-out/` files** (`+574 / -186`, preserved untouched):
  - `graphify-out/.graphify_build_state.json`
  - `graphify-out/.graphify_labels.json.sig`
  - `graphify-out/.graphify_labels.pending.json`
  - `graphify-out/.graphify_partition_cache.json`
  - `graphify-out/GRAPH_REPORT.md`
  - `graphify-out/cache/stat-index.json`
  - `graphify-out/graph.html`
  - `graphify-out/graph.json`
  - `graphify-out/manifest.json`
- **Zero other tracked files are modified.**

### 1.3 Recent 20 Commits (`git log --oneline --decorate -20`)
| # | Commit | Summary |
|---:|---|---|
| 1 | `aa1ecf4` *(HEAD, origin/feat)* | `test(phase8-batch-a): add Batch A verification/captures, update P8-B1 test & mark Batch A verified in roadmap` |
| 2 | `c5a492c` | `fix(phase8-batch-a): polish Prehistoric log table, flush PRV_02 plinth, clean _exit_tree & import new textures` |
| 3 | `abfbf1c` | `feat(phase8-p8-30): rebuild Roman Via Appia as continuous mitered basalt spline roads` |
| 4 | `6e040a9` | `feat(phase8-p8-27): build primitive rough-logs & tree-trunks Prehistoric duel table` |
| 5 | `5f42848` | `fix(phase8-p8-25): grade river approaches and align Prehistoric bridge-to-road junctions` |
| 6 | `1930781` | `feat(phase8-p8-24): tighten Prehistoric Ukraine strategic camera zoom-in cap` |
| 7 | `4dab8ae` | `perf(phase8-p8-23): preload pravek_ua assets, keep warm region cache, precompute terrain grid & slice build` |
| 8 | `52f4c6d` | `docs(phase8): add playtest review roadmap P8-22..P8-33 with Batch A/B/C plan` |
| 9 | `5d275a6` *(backup/pre-phase8-batch-a)* | `docs(phase8-p0): mark P8-01, P8-02, P8-03 verified in roadmap & TO-DO-LIST` |
| 10 | `4193109` | `fix(phase8-p0): P8-03 zero-float Prehistoric Ukraine grounding audit, GLB pivot normalization & slope skirts` |
| 11 | `0ade11a` | `fix(phase8-p0): P8-02 eliminate loading/travel camera snap, spinner pivot drift & campaign-entry shift` |
| 12 | `867030e` | `feat(phase8-p0): P8-01 unlock all Demo campaign eras (incl. Rome) without save mutation` |
| 13 | `90eb033` *(backup/pre-phase8-b1)* | `docs: add prioritized human playtest roadmap` |
| 14 | `31146e3` | `fix(merge): restore upstream Bohemia/Chicago/Rome 360 horizons and sync Rome contextual-card test` |
| 15 | `4ee23ff` | `docs(phase7): final living opponents report, perf benchmark & TO-DO-LIST` |
| 16 | `1461ca0` | `feat(phase7): living opponents, gaze/ambient scheduler, physical card choreography, reactions & arena cloth sway` |
| 17 | `63b2778` | `merge(phase7): integrate origin/main (e49324c, ef255ea) into feat/ch1-bw-motion-comics` |
| 18 | `4aa28b9` *(backup/pre-phase7)* | `docs(phase6): final human playtest & visual overhaul report, perf benchmark & TO-DO-LIST` |
| 19 | `74754c0` | `feat(phase6-d-e): era-specific battle tables, rigid-bust animations, campfire smoke, green odor wisps & UX polish` |
| 20 | `38473f4` | `feat(phase6-c): Prehistoric relief/sun/bridge rocks/road fix, bird banking & Rome mountains/sea/clouds` |

### 1.4 Untracked Files Summary (1,826 Total — Preserved Untouched)
| Top-Level Folder | Count | Primary Contents |
|---|---:|---|
| `docs` | 867 | Historical/QA images & local logs |
| `assets` | 354 | Mostly Godot `.import` sidecars + **untracked source/runtime textures listed below** |
| `art_src` | 315 | Local art backups (`backup_*`, `krea_*`, `nanobanana_*`, `video_orig`) |
| `reports` | 147 | Local QA reports & captures |
| `tools` | 77 | Mostly `.uid` sidecars + `.cache_ne/` GeoJSON + `verify_steam_service.gd` |
| `scripts` | 34 | Mostly `.uid` sidecars + `scripts/core/steam_service.gd` |
| `shaders` | 14 | Godot `.uid` sidecars |
| `dist` | 10 | Exported Demo & historical QA executables |
| `graphify-out` | 7 | Pre-existing local graphify cache files |
| `.tmp_mobile_test_profile` | 1 | Local test profile folder |

**Notable untracked non-`.uid`/non-`.import` files present locally (clean-clone awareness):**
- `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd`
- `assets/models/opponents/rim_caesar_Image_0.webp`, `rim_caesar_Image_1.webp`, `rim_centurion_Image_0.webp`, `rim_centurion_Image_1.webp`
- `assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge_pravek_bridge_timber_albedo.png`
- `assets/campaigns/pravek_ua/environment/buildings/prv_hearth_circle_shrine_pravek_bridge_timber_albedo.png`
- `assets/models/globe_diorama/globe_landmark_giza_krea3d_{diffuse,normal,orm}.jpg`
- `assets/story/source/COMIC_*/*.png`

---

## 2. Previous Change Verification Matrix

Permitted statuses used strictly: `NOT IMPLEMENTED`, `IMPLEMENTED BUT NOT CONNECTED`, `IMPLEMENTED BUT OVERRIDDEN`, `IMPLEMENTED BUT NOT EXPORTED`, `EXPORTED BUT NOT VISUALLY VERIFIED`, `AUTOMATED VERIFIED`, `GPU VISUALLY VERIFIED`, `HUMAN PLAYTEST CONFIRMED`, `REGRESSION DETECTED`.

> **Important:** **Zero** Phase 8 items are marked `HUMAN PLAYTEST CONFIRMED` — all verified items below await your live playtest of the newly exported `aa1ecf4` build.

| Requested Change | Task ID | Code Changed? | Commit | Script / Scene / Resource | Referenced at Runtime? | Selected When Game Runs? | Inside Latest `aa1ecf4` EXEs? | Visually Verified (GPU)? | Human Confirmed? | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Unlock all Demo campaign regions (`pravek_ua`, `antika`, `rim`) w/o save mutation | `P8-01` | Yes | `867030e` | `scripts/lialo_catalog.gd`, `scripts/world/campaign_route_network.gd` | Yes (`global_world_globe_3d.gd`) | Yes (when `is_demo_build()`) | Yes (`lialo_catalog.gdc`) | Yes (`p8_01_*.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Fix loading-screen rotation/shifting & campaign-entry glitch | `P8-02` | Yes | `0ade11a` | `snake_loading_screen.gd`, `globe_travel_transition.gd`, `regional_map_25d.gd` | Yes | Yes | Yes (`snake_loading_screen.gdc`, `globe_travel_transition.gdc`) | Yes (`p8_02_*.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Fix floating objects on Prehistoric Ukraine (`floating_count=0`) | `P8-03` | Yes | `4193109` | `campaign_asset_registry.gd`, `campaign_biome_populator.gd`, `encounter_location_3d.gd`, `regional_env_diorama_25d.gd` | Yes | Yes (`checked=739`) | Yes | Yes (`p8_03_*.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Diagnose & optimize long Prehistoric Ukraine loading delay | `P8-23` | Yes | `4dab8ae`, `c5a492c` | `world_resource_manager.gd`, `campaign_asset_registry.gd`, `regional_map_25d.gd`, `regional_env_diorama_25d.gd` | Yes | Yes (cold `899ms`, warm `0.01ms`) | Yes (`world_resource_manager.gdc`, `regional_env_diorama_25d.gdc`) | Yes (`verify_phase8_batch_a.gd` + RTX 4060 log) | Pending | `GPU VISUALLY VERIFIED` |
| Reduce Prehistoric Ukraine zoom-in cap (~half or less) | `P8-24` (`P8-10`) | Yes | `1930781` | `scripts/world/campaign_camera_config.gd` (`0.34..0.52`, `-57%` span) | Yes (`_min_zoom/_max_zoom/_default_zoom`) | Yes | Yes (`campaign_camera_config.gdc`) | Yes (`after_pravek_{min,default,max}_zoom.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Fix Prehistoric Ukraine bridge & road connection (both banks flush) | `P8-25` | Yes | `5f42848`, `c5a492c` | `scripts/ui/regional_env_diorama_25d.gd` (`_compute_pravek_bridge_anchor`, `_sample_terrain_h`, `_build_smooth_catmull_roads`) | Yes | Yes (west diff `0.030m`, east diff `0.025m`) | Yes (`regional_env_diorama_25d.gdc`) | Yes (`after_pravek_bridge_{close,overview}.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Primitive rough-logs & tree-trunks Prehistoric duel table | `P8-27` (`P8-16`) | Yes | `6e040a9` | `scripts/battle/prehistoric_log_table_builder.gd`, `scripts/battle_table_3d.gd`, `assets/textures/table/pravek_rough_bark_*.png` | Yes (`_setup_3d_table_and_props` & `apply_era_table_theme`) | Yes (hides `BattleTableGLB`, felt, outer brass rings & `BrassRimBatch`) | Yes (`prehistoric_log_table_builder.gdc`, `battle_table_3d.gdc`, both `.ctex`) | Yes (`after_pravek_table_{gameplay,angle}.png`, `after_egypt_table_unchanged.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Continuous mitered Roman Via Appia roads & cobblestone texture | `P8-30` (`P5-21`) | Yes | `abfbf1c` | `scripts/world/rome_campaign_world_builder.gd`, `assets/textures/regional_env/rome_via_appia_cobble_*.png` | Yes (`_build_via_appia_roads`, `6,840` verts) | Yes | Yes (`rome_campaign_world_builder.gdc`, both `.ctex`) | Yes (`after_rome_roads_{overview,closeup}.png`) | Pending | `GPU VISUALLY VERIFIED` |
| Living opponents, gaze/ambient scheduler, physical card choreography & banner sway | `P7-02..07` | Yes | `1461ca0` | `character_presenter.gd`, `character_gaze_ambient.gd`, `opponent_card_choreographer.gd`, `battle_arena_environment.gd` | Yes | Yes (`32/32 PASS`) | Yes | Yes (Phase 7 captures) | Pending (`P7-11`) | `GPU VISUALLY VERIFIED` |
| Opening comic `p5` woodcut rework & `p4/p5/p8` falling-snow loop | `P6-04` | Yes | `0d9841f` | `comic_cutscene_player.gd`, `assets/story/comics/COMIC_GLOBAL_OPENING/` | Yes | Yes (`39/39 PASS`) | Yes | Yes (Phase 6 captures) | Pending (`P6-16`) | `GPU VISUALLY VERIFIED` |
| **Runtime build manifest banner (`assets/meta/build_manifest.json`)** | Hygiene | **No** | Stale (`a8dae19`) | `assets/meta/build_manifest.json`, `scripts/core/build_identity.gd` | Yes (prints on startup!) | **Prints WRONG commit `a8dae19`!** | Yes (stale file packed) | N/A | N/A | **`REGRESSION DETECTED`** |
| Power-Card flagship architecture & per-card cinematics | `P8-04`, `P8-07` | No | — | Not yet created | No | No | No | No | No | `NOT IMPLEMENTED` |
| Cinematic campaign-entry transition before comic | `P8-05` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Replace `p8` snow with monochrome breeze effect | `P8-06` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Distinct Mage/Thief/Knight visual identities | `P8-08` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Articulated independent head/neck/arm/shoulder motion | `P8-09` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Boost Prehistoric terrain detail ~3× | `P8-11` (`P5-14`) | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Remove out-of-place Prehistoric building | `P8-12` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Natural Prehistoric river entry/exit | `P8-13` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Differentiate Prehistoric stops 2 & 3 | `P8-14` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Improve Prehistoric arena right-side parchment table & gates | `P8-17` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Hover animation for `"Prehistory of Ukraine"` title | `P8-18` (`P5-12`) | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| World-map expansion: Siberia / Agartha / Moon | `P8-19..21` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Character-free environmental opening comic (`p2..p5`) | `P8-22` | No *(proposal written)* | — | Proposal in `PHASE8_HUMAN_PLAYTEST_ROADMAP.md` | No | No | No | No | No | `NOT IMPLEMENTED` |
| Distinct Prehistoric building variation | `P8-26` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Improved Ancient Egypt desert dunes | `P8-28` | No | — | — | No | No | No | No | No | `NOT IMPLEMENTED` |
| Redesign 3D Egyptian character (`opp_antika.glb`) to match Prehistoric style | `P8-29` | No *(audit captured)* | — | `audit_egypt_vs_pravek_chars.png` | N/A | N/A | Old `opp_antika.glb` still packed | Audited | No | `NOT IMPLEMENTED` |
| Roman buildings visual polish | `P8-31` | No *(audit captured)* | — | `audit_rome_buildings_mountains.png` | N/A | N/A | Old GLBs still packed | Audited | No | `NOT IMPLEMENTED` |
| Sharper distant northern Roman mountains | `P8-32` | No *(audit captured)* | — | `audit_rome_buildings_mountains.png` | N/A | N/A | Old shader/height still packed | Audited | No | `NOT IMPLEMENTED` |
| 5× Roman map playable footprint expansion | `P8-33` | No *(plan written)* | — | Proposal in `PHASE8_HUMAN_PLAYTEST_ROADMAP.md` | N/A | N/A | Current `92×58` packed | N/A | No | `NOT IMPLEMENTED` |

---

## 3. Exported Build & Embedded PCK Forensic Audit

### 3.1 All 16 Executables Found in Repository Disk
**Only the two highlighted `2026-12-23` EXEs contain Phase 8 Batch A (`aa1ecf4`). The other 14 are historical legacy builds and MUST NOT be used for current playtesting.**

| Executable Path | Size (Bytes) | Modified (Local) | Status |
|---|---:|---|---|
| **`D:\downpour-godot\dist\demo\LIALO_Demo.exe`** | **`868,693,200`** | **`2026-12-23 00:43:55`** | **CURRENT DEMO (`aa1ecf4`)** |
| **`D:\downpour-godot\build\windows\v0.5.0\LIALO.exe`** | **`1,071,619,576`** | **`2026-12-23 00:48:28`** | **CURRENT DESKTOP (`aa1ecf4`)** |
| `D:\downpour-godot\build\windows\LIALO.exe` | `500,974,352` | `2026-12-04 15:57:57` | LEGACY |
| `D:\downpour-godot\build\windows\v0.3.0\LIALO.exe` | `529,015,680` | `2026-12-06 00:39:46` | LEGACY |
| `D:\downpour-godot\build\windows\v0.4.0\LIALO.exe` | `529,720,880` | `2026-12-06 11:27:25` | LEGACY |
| `D:\downpour-godot\build\windows\v0.4.1\LIALO.exe` | `529,837,064` | `2026-12-06 12:44:22` | LEGACY |
| `D:\downpour-godot\build\windows\v0.4.2\LIALO.exe` | `546,409,872` | `2026-12-06 14:23:02` | LEGACY |
| `D:\downpour-godot\build\windows\v0.4.3\LIALO.exe` | `544,755,112` | `2026-12-06 17:58:27` | LEGACY |
| `D:\downpour-godot\build\windows\v0.4.3.1\LIALO.exe` | `544,831,896` | `2026-12-06 19:01:41` | LEGACY |
| `D:\downpour-godot\dist\qa\phase4\551fa42_p4\LIALO_Demo.exe` | `810,667,056` | `2026-12-20 21:04:06` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4\551fa42_p4\extracted_verify\LIALO_Demo.exe` | `810,667,056` | `2026-12-20 21:04:06` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4_1\a34593c\LIALO_Demo.exe` | `810,886,640` | `2026-12-21 17:44:58` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4_2\db35a27\LIALO_Demo.exe` | `803,478,944` | `2026-12-21 21:24:50` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4_2\db35a27\extracted_verify\LIALO_Demo.exe` | `803,478,944` | `2026-12-21 21:26:27` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4_2\a8dae19\LIALO_Demo.exe` | `803,479,616` | `2026-12-21 21:33:08` | LEGACY QA |
| `D:\downpour-godot\dist\qa\phase4_2\a8dae19\extracted_verify\LIALO_Demo.exe` | `803,479,616` | `2026-12-21 21:37:38` | LEGACY QA |

### 3.2 Direct Binary PCK v4 Verification (`GDPC`, Godot `4.7.2`, `fmt=4`, `flags=2`)
Both current EXEs were parsed directly from their embedded `GDPC` PCK directory:

- **`D:\downpour-godot\dist\demo\LIALO_Demo.exe`**
  - Size: `868,693,200` B (`828.45 MB`) | SHA-256: `049C258F4FB1C8433364EF56D78D94F65FC167504103FB90712A71B53A963297`
  - Packed files: **`4,148`** (`dir_base=758930640`)
  - 10s OpenGL 3.3 smoke launch: `ALIVE_10S=True`, `STDERR_LINES=2` (`ERROR: Unrecognized UID: "uid://chbn04tbyrjgf".` — pre-existing UID reference, unrelated to Batch A).
- **`D:\downpour-godot\build\windows\v0.5.0\LIALO.exe`**
  - Size: `1,071,619,576` B (`1,021.98 MB`) | SHA-256: `6DE7731ED0644F000F8DAF9C0D9A2D93C22D3E56EC3B9E5B965D2DD7B2E76345`
  - Packed files: **`4,479`** (`dir_base=961818592`)
  - 10s OpenGL 3.3 smoke launch: `ALIVE_10S=True`, `STDERR_LINES=0`.

| Key Resource Inside Embedded PCK | Packed Size (Bytes) | MD5 (12-char) | Present in Demo & Desktop? |
|---|---:|---|---|
| `scripts/battle/prehistoric_log_table_builder.gdc` (+ `.gd.remap`) | `11,171` | `b0b49165f3f4` | **Yes (both)** |
| `scripts/battle_table_3d.gdc` | `712,838` | `1465e6d481cd` | **Yes (both)** |
| `scripts/world/campaign_camera_config.gdc` | `2,157` | `f32fb1d70bab` | **Yes (both)** |
| `scripts/ui/regional_env_diorama_25d.gdc` | `94,417` | `b89d3f3c3dfb` | **Yes (both)** |
| `scripts/world/rome_campaign_world_builder.gdc` | `39,677` | `528b8356d411` | **Yes (both)** |
| `scripts/world/world_resource_manager.gdc` | `30,569` | `2a2d3913b5fc` | **Yes (both)** |
| `scripts/lialo_catalog.gdc` | `99,405` | `94bcdcd809e2` | **Yes (both)** |
| `scripts/ui/snake_loading_screen.gdc` | `24,290` | `cf33f7fabf0c` | **Yes (both)** |
| `scripts/world/globe_travel_transition.gdc` | `15,922` | `36a50f7db947` | **Yes (both)** |
| `.godot/imported/pravek_rough_bark_albedo.png-*.ctex` (+ `.import`) | `135,182` | `20e92a6d4618` | **Yes (both)** |
| `.godot/imported/pravek_rough_bark_normal.png-*.ctex` (+ `.import`) | `237,334` | `2828c3271891` | **Yes (both)** |
| `.godot/imported/rome_via_appia_cobble_albedo.png-*.ctex` (+ `.import`) | `536,890` | `811b82ce3bc3` | **Yes (both)** |
| `.godot/imported/rome_via_appia_cobble_normal.png-*.ctex` (+ `.import`) | `665,564` | `4bd2aed2085c` | **Yes (both)** |
| `assets/meta/build_manifest.json` | `430` | `e3c146fa8513` | **Yes — STALE (`a8dae19`, 2026-12-21)!** |
| `.godot/imported/opp_antika.glb-*.scn` | `568,204` | `6425d0cbed70` | Yes (legacy bust; `P8-29` pending) |
| `.godot/imported/prv_steppe_scout.glb-*.scn` | `758,526` | `0bcdd4c6bdbb` | Yes |

### 3.3 Critical Build-Identity Discrepancy Found
- **`assets/meta/build_manifest.json` was NOT regenerated before exporting!**
  - Actual contents inside **both** `aa1ecf4` EXEs:
    - `"game_version": "0.5.0-demo-phase4.2"`
    - `"full_commit": "a8dae19c8b05d4ebfd6ff9e64d47de95586aff0e"`
    - `"build_timestamp_utc": "2026-12-21T20:31:29Z"`
  - Consequence: When the game launches, stdout prints `LIALO BUILD | a8dae19 | feat/ch1-bw-motion-comics | GL_COMPATIBILITY` even though the compiled `.gdc`/`.ctex` payloads inside the PCK are **provably** from `aa1ecf4` (`2026-12-23`).

---

## 4. Root-Cause Investigation of Previously Missing Runtime Changes

1. **Prehistoric Duel Table (`P8-16` → `P8-27`):**
   - **Why it looked unchanged in the earlier playtest:** The model/builder was **never created** prior to Batch A (`P8-16` was unchecked `[ ]`). In Phase 6 (`74754c0`), `BattleTable3D.apply_era_table_theme("pravek_ua")` only recolored material slots on `battle_table.glb` and set `era_style=1.0`, leaving the ornate circular tavern table and `BrassRimBatch` visible.
   - **Current verified state (`aa1ecf4`):** `PrehistoricLogTableBuilder.build_table(self)` is called at `battle_table_3d.gd:1889`, toggled solely by `apply_era_table_theme()` (invoked at `battle_table_3d.gd:12233` with `active_era.get("id", "stredovek")`). In `pravek_ua`, `_battle_table_glb`, `_table_felt_mesh`, `_astrolabe_outer_fixed`, `_astrolabe_rot_ring`, and `_brass_rim_batch` are all hidden; zero overriding scenes exist. Verified in PCK of both EXEs and live OpenGL 3.3 gameplay/angled screenshots.
2. **Prehistoric Zoom-In (`P8-10` → `P8-24`):**
   - Previously unchecked; `CampaignCameraConfig` still allowed `0.78`. Now `0.34..0.52` (`-57%` span), verified in PCK and GPU screenshots.
3. **Prehistoric Bridge & Road Seam (`P8-25`):**
   - Previously terrain embankments rose sharply to `+0.674..0.980m` burying the road (`y=0.16m`) short of the bridge deck lip (`y=0.255m`), while sideways `BridgeRampSill` boxes poked out of the bank. Fixed in `5f42848`/`c5a492c`, verified flush (`-0.030m` west / `+0.025m` east) and `floating_count=0` (`739` checked).
4. **Roman Continuous Roads (`P5-21` → `P8-30`):**
   - Previously each segment emitted an independent rotated rectangle with pale travertine wall texture. Rebuilt in `abfbf1c` with clamped mitered 5-vertex continuous spline strips (`6,840` verts) and `1024×1024` basalt *selce* + travertine curb textures, packed in both EXEs and GPU verified.
5. **Prehistoric Ukraine Cold Loading Delay (`P8-23`):**
   - Previously `pravek_ua` was completely absent from `WorldResourceManager` (`queued=0`), terrain ran `4×` redundant noise evaluations (`4,752ms`), and `close_region()` destroyed `_era_root` (`2,513ms` warm). Fixed in `4dab8ae`/`c5a492c`: `899.15ms` cold (**-94.2%**), `0.01ms` warm (`steps=0`).
6. **Build Confusion Hazards Discovered:**
   - Stale `assets/meta/build_manifest.json` (`a8dae19` printed on startup instead of `aa1ecf4`).
   - 14 legacy `.exe` files still sit inside `build/windows/` and `dist/qa/`.
   - Several runtime textures referenced by GLBs/scripts remain untracked locally (listed in §1.4).

---

## 5. `TO-DO-LIST.md` Accuracy Check & Gate Before Batch B/C

- **TODO Accuracy:** Verified consistent with runtime/PCK evidence:
  - Phase 8 Batch 1 (`P8-01`, `P8-02`, `P8-03`) and Batch A (`P8-23`, `P8-24`, `P8-25`, `P8-27`, `P8-30`, plus deduplicated `P8-10`, `P8-16`, `P5-21`) are marked `[x]` with explicit **`pending human playtest`** notes.
  - All unstarted items (`P8-04`–`P8-09`, `P8-11`–`P8-15`, `P8-17`–`P8-22`, `P8-26`, `P8-28`, `P8-29`, `P8-31`, `P8-32`, `P8-33`) remain strictly `[ ]`.
- **Recommended Hygiene Before Starting Batch B (Awaiting Go-Ahead):**
  1. Re-run `python tools/generate_build_manifest.py` before every EXE export (eliminates the stale `a8dae19` banner).
  2. Decide whether to commit the untracked runtime assets listed in §1.4 (`rim_caesar_Image_*.webp`, `rim_centurion_Image_*.webp`, `prv_river_timber_bridge_pravek_bridge_timber_albedo.png`, `globe_landmark_giza_krea3d_*.jpg`, `scripts/core/steam_service.gd`) for clean-clone reproducibility.
  3. Complete human playtest of **`D:\downpour-godot\dist\demo\LIALO_Demo.exe`** (`049C258F...`) and confirm approval on the `P8-22` comic panel proposal and `P8-29` Egyptian character asset path before Batch B/C implementation begins.
