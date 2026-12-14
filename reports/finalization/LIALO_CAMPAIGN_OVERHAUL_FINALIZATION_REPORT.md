# LIALO Campaign Overhaul — Finalization, Release Gate & Merge Readiness Report

**Repository:** `sabyznys-afk/LIALO`  
**Finalization Branch:** `feat/post-merge-milestone-v051` (branched off `feat/campaign-overhaul-renaissance` @ `908dc9e`)  
**Protected Ancestors (`UNTOUCHED`):** `main` (`600325c`), PR #5 `fix/performance-release-jan-2027` (`5b1be28`), PR #6 `art/human-artist-review-gallery` (`aa905ea`)  
**Engine / GPU Reference Environment:** Godot `4.7.2.stable`, `GL Compatibility / OpenGL 3.3`, Windows x64, `NVIDIA GeForce RTX 4060`  
**Decision Status:** **READY FOR OWNER REVIEW** *(NOT ready for automatic merge into `main` until owner visual approval and foreground human playtesting complete)*  

---

## 1. Executive Summary

The **LIALO Campaign Overhaul Finalization Pass** (`feat/post-merge-milestone-v051`) closes verified campaign progression defects, validates all 50 encounters deterministically across all five eras, closes the `cerven` and `gula` hand-drawn suit outline wash gaps in the non-destructive review gallery, expands automated player-journey verification to 33 checks, aligns dual-resolution OpenGL 3.3 performance metrics under budget, and confirms portable toolchain hygiene with zero secret leakage.

- **Verified:** Code architecture, 4 resolved progression bugs (including a live optional-stop unlock soft-lock across all 5 eras), 695/695 deterministic encounter validation checks, all **18 executed automated Godot headless suites** (`6/6` CORE + `12` extended suites + campaign/UX/i18n/audio/motion checks, zero failures), `verify_toolchain.py --secret-scan --fresh-env` (`exit 0`, `0` secrets), and dual-resolution `1366×768` / `1920×1080` OpenGL 3.3 GPU captures (`147–186` map draw calls `< 450`; `797` live battle draw calls `< 900`; `1.66s–2.47s` boot `< 5s`).
- **Implemented but Not Independently Verified:** Long-session multi-hour continuous desktop soak across all 50 sequential stops and 14 tavern events; subjective game feel across real mouse/controller cadence; and cross-machine multiplayer over WAN.
- **Requires Human Approval:** Owner merge decision into `main`, final production swap of approved card suits into `assets/ui/suits/`, human artist Wave 1 asymmetry paint-overs + `7` dark comic replacements, Wave 2 core character polish, and foreground human desktop playtesting.
- **Blocked by External Dependency:** Steamworks Partner onboarding (AppID assignment, tax verification, and native GodotSteam GDExtension packaging) and a second physical/VPN host for live WAN multiplayer testing; `gh` CLI is absent in this local shell so GitHub PR metadata was verified via `git fetch --all --prune` and `git merge-base`.
- **Deferred Intentionally:** Updating 7 obsolete `GhostShroudGLB` assertions in `verify_master_overhaul.gd` (kept `confirmed_headless: false` in `tools/run_all_verifiers_headless.gd` until converted to canonical `25d_multi/theodoric/`), converting `.NET` infrastructure (none exists in this pure GDScript repository), and merging PR #5, PR #6, or `feat/campaign-overhaul-renaissance` without owner approval.

---

## 2. Final Architecture Overview

1. **Two-Level Campaign Navigation (`Verified`):**
   - **Global 2D Historical Atlas** ([scripts/ui/global_campaign_atlas_2d.gd](../../scripts/ui/global_campaign_atlas_2d.gd)) connects the 5 chronological eras (`antika -> rim -> stredovek -> objavy -> prohibicia`) while deferring legacy `WORLD_3D` storm-cloud initialization lazily in `DownpourRoot._ready()` ([scripts/downpour_root.gd](../../scripts/downpour_root.gd)).
   - **Regional 2.5D Maps** ([scripts/ui/regional_map_25d.gd](../../scripts/ui/regional_map_25d.gd), [scripts/ui/regional_env_diorama_25d.gd](../../scripts/ui/regional_env_diorama_25d.gd), [scripts/ui/pirate_ocean_map_3d.gd](../../scripts/ui/pirate_ocean_map_3d.gd)) expose 10 frameless clickable landmarks per era (`50` total), batched static meshes (`MonumentStatic` via `MeshBatchHelper`), `<= 2` active lights per scene, and anti-overlap hover/selected plates preserving `ui_left`/`ui_right`/`ui_accept` keyboard navigation.
2. **Encounter Atlas & Progression Kernel (`Verified`):**
   - [`CampaignEncounterAtlas`](../../scripts/campaign/campaign_encounter_atlas.gd) defines `50` encounters across `6` encounter types (`DUEL`: 15, `TACTICAL_TRIAL`: 10, `SIDE_CONTRACT`: 10, `EVENT_PACT`: 5, `ELITE`: 5, `BOSS`: 5), `30` unique rules (`30/30` wired), and `5` objective types (`SCORE_RACE`: 25, `GOLD_WAGER`: 7, `EMPTY_HAND_FIRST`: 6, `COMBO_CONTRACT`: 6, `SURVIVE_ROUNDS`: 6).
   - [`SaveStore`](../../scripts/core/save_store.gd) + [`Catalog`](../../scripts/lialo_catalog.gd) maintain `v250` backwards-compatible save migration (`completed_encounters`, `era_encounter_idx`, `city_stars`, `ascension`) without modifying `SAVE_SCHEMA_VERSION`.
3. **Presentation, Audio & Onboarding (`Verified`):**
   - **Shader-Free Comics:** [`ComicCutscenePlayer`](../../scripts/ui/comic_cutscene_player.gd) defaults to `shader_free_mode = true` (`0` active shaders, tween/opacity/parallax presentation).
   - **Visual Combat Grammar & Motion:** [`GameplayVisualGrammar`](../../scripts/battle/gameplay_visual_grammar.gd) (`10/15 = 66.7%` visually transformed/replaced recurring channels) + `UiMotion` (`Reduced Motion` respected) + 4-layer `25d_multi/<cid>/` rigs (`29/29` verified) + 5-bus `GameAudio` / `MusicDirector` + 10-locale `LialoI18n`.
4. **Multiplayer & Isolated Integrations (`Verified Locally / Isolated WIP`):**
   - `MpConfig`, `MpAuthority`, `MpBattleTable3D`, and `MpLobbyOverlay` support `FFA`, `TEAM_2V2`, `KING_OF_TABLE`, and `COOP_RAID`.
   - Local untracked Steamworks stubs (`scripts/core/steam_service.gd`, `tools/verify_steam_service.gd`) remain intentionally uncommitted and excluded from the release branch.

---

## 3. Completed Implementation (`feat/post-merge-milestone-v051`)

| Commit | Summary | Key Modified Files | Category |
|---|---|---|---|
| `d9888f7` | Repaired 3 progression bugs (`city_stars` encounter key, tutorial win isolation, boss replay guard + Ascension reset) and aligned `verify_campaign_g1.gd` with lazy World3D boot | `scripts/downpour_root.gd`, `tools/verify_campaign_g1.gd` | Verified |
| `7bf18e4` | Balanced directional sunlight, ambient tones, and terrain vertex albedo across 4 regional 2.5D dioramas within `<= 2` active lights | `scripts/ui/regional_env_diorama_25d.gd` | Visually Verified |
| `3bce8aa` | Hardened `human_art_ingest.py` portability, non-destructive manifest handling, shadow hairline trimming, `32px` exports, `VII` card-corner checks; aligned `docs/art_review/relics/index.md` as Frozen `Approved` | `tools/human_art_ingest.py`, `docs/art_review/suits/*`, `docs/art_review/relics/index.md` | Visually Verified |
| `2890ce0` | Added end-to-end `verify_player_journey_ux.gd` (24 initial checks) and registered overhaul suites in `tools/run_all_verifiers_headless.gd` | `tools/verify_player_journey_ux.gd`, `tools/run_all_verifiers_headless.gd` | Verified |
| `35af0c9` | Captured dual-resolution OpenGL 3.3 GPU metrics (`RTX 4060`) & authored baseline `reports/next_milestone/` suite | `reports/pre_merge/gpu_dual_res_metrics.json`, `docs/art_review/assets/pre_merge/*`, `reports/next_milestone/*` | Visually Verified |
| `2cb4abb` | **Closed optional-stop unlock deadlock** via `next_main_encounter_idx()`, diversified `6` `SCORE_RACE` stops so all 5 objectives appear in every era, and created deterministic `verify_campaign_encounters.gd` (`695/695`) | `scripts/campaign/campaign_encounter_atlas.gd`, `scripts/downpour_root.gd`, `tools/verify_campaign_encounters.gd` | Verified |
| `88e902f` | Closed upper heart/bell outline wash gaps in `tools/human_art_ingest.py` (`MaxFilter(15)` + isotropic circular `GaussianBlur(4.2) > 68.0` + `< 80px` island cleanup); updated suit review gallery | `tools/human_art_ingest.py`, `docs/art_review/assets/suits/*`, `docs/art_review/suits/{index,cerven,gula}.md` | Visually Verified |
| `2d05ff3` | Expanded `verify_player_journey_ux.gd` to **33 checks**, fixed headless camera settle wait in `verify_gameplay_overhaul.gd` (preserving `-74.0 ± 3.0`), and enabled `gameplay-overhaul` + `campaign-encounters` in `EXTENDED_REGISTRY` | `tools/verify_player_journey_ux.gd`, `tools/verify_gameplay_overhaul.gd`, `tools/run_all_verifiers_headless.gd` | Verified |

---

## 4. Resolved Defects

1. **Optional-Stop Progression Soft-Lock Across All 5 Eras (`2cb4abb` — Critical, Verified):**
   - *Root Cause:* Winning encounters `0` and `1` advanced `era_encounter_idx` to `2`. Because encounter `2` in each era is marked `is_optional: true`, winning it never incremented `era_encounter_idx`, while `is_encounter_unlocked()` checked `enc_idx <= cur_idx`, leaving encounters `3..9` permanently unreachable.
   - *Fix:* Added `CampaignEncounterAtlas.next_main_encounter_idx(era_id, cur_enc_idx)` to skip consecutive optional indices after completing mandatory milestones, updated `is_encounter_unlocked()` to bypass completed optional cursors defensively, and wired `DownpourRoot._on_match_won_details()` to advance using `next_main_encounter_idx()`. Verified across all 50 stops by `tools/verify_campaign_encounters.gd` and `tools/verify_player_journey_ux.gd`.
2. **`city_stars` 10-Encounter Key Collision (`d9888f7` — Verified):**
   - *Root Cause:* `_on_match_won_details()` stored star ratings using `"%s_%d" % [e_id, won_stage_idx]` (`0..3`), overwriting earlier stops whenever encounters `4..9` completed, while maps queried `"%s_%d" % [e_id, enc_idx]` (`0..9`).
   - *Fix:* Keyed `city_stars` by `encounter_idx` when `>= 0` (retaining legacy fallback). Verified in `verify_player_journey_ux.gd`.
3. **Tutorial Win Leaking Into Campaign State (`d9888f7` — Verified):**
   - *Root Cause:* Trailing `else:` inside `_on_match_won_details()` could mutate campaign counters even when `is_tut_match` was true.
   - *Fix:* Guarded with `elif not is_tut_match:`. Verified in `verify_player_journey_ux.gd`.
4. **Boss Replay Re-Trigger & Stale Ascension Counters (`d9888f7` — Verified):**
   - *Root Cause:* Replaying an already-cleared Era Boss re-queued win comics and evaluated Ascension, while a true 5-era Ascension reset `era_cleared` without resetting `era_encounter_idx` (`0`) or `completed_encounters` (`[]`).
   - *Fix:* Tracked `was_era_already_cleared` pre-mutation and reset all three dictionaries cleanly on Ascension. Verified in `verify_player_journey_ux.gd`.
5. **Suit Outline Wash Gaps in `cerven` & `gula` Review Candidates (`88e902f` — Visually Verified):**
   - *Root Cause:* Two thin upper contour gaps in the original pencil sketches allowed seed-fill to treat internal heart lobes and upper bell domes as exterior background; early `MaxFilter(11)` caused square corner artifacts.
   - *Fix:* Replaced square dilation in `tools/human_art_ingest.py` (`build_enclosed_interior_mask`) with smooth isotropic Gaussian circular dilation (`GaussianBlur(4.2) > 68.0`) over darkened strokes plus `< 80px` exterior speckle removal. Production `assets/ui/suits/` was NOT overwritten.
6. **Stale Verifier Harness Drift (`d9888f7`, `2d05ff3` — Verified):**
   - Aligned `tools/verify_campaign_g1.gd` to explicitly test both lazy `world_3d_root` deferral on boot (`0` clouds) and post-`WORLD_3D` storm initialization (`5` clouds).
   - Fixed fixed-35-frame camera pitch polling in `tools/verify_gameplay_overhaul.gd` to allow up to 180 headless lerp frames while preserving the exact `-74.0 ± 3.0` pitch assertion (`ALL 7 GROUPS & 6 SCREENSHOTS PASSED`).

---

## 5. Encounter Integrity Results (`tools/verify_campaign_encounters.gd` — `695 passed, 0 failed`)

Executed [`tools/verify_campaign_encounters.gd`](../../tools/verify_campaign_encounters.gd) deterministically against [`CampaignEncounterAtlas`](../../scripts/campaign/campaign_encounter_atlas.gd) under an isolated profile (`exit 0`):

- **Structural Coverage:** `5` eras × `10` sequential stops = **`50` unique encounter IDs**, exact `encounter_idx` (`0..9`), Boss strictly at `idx == 9` (`target_mult >= 1.25`), non-boss stops (`target_mult >= 0.70`), positive gold + bilingual (`reward_en`/`reward_cs`) definitions.
- **Asset & Rule Wiring:** `50/50` `char_25d_id` paths resolve to existing `res://assets/characters/25d_multi/<id>/L1_torso.png` assets; **`30` unique `boss_mod` keys across all 50 encounters (`0` empty, `30/30` referenced in `EncounterRulesEngine` or `BattleTable3D`)**.
- **Diversified Objective Balance (`2cb4abb`):** Reassigned 6 stops (`ANT_02_CATARACT -> GOLD_WAGER(55)`, `ANT_05_SIWA_OASIS -> EMPTY_HAND_FIRST`, `RIM_02_OSTIA -> GOLD_WAGER(65)`, `STR_02_NUREMBERG -> EMPTY_HAND_FIRST`, `STR_09_VYSEHRAD -> SURVIVE_ROUNDS(4)`, `OBJ_09_FORT_CHARLES -> SURVIVE_ROUNDS(4)`):
  - `SCORE_RACE`: **25** (reduced from 31; max `5` per era)
  - `GOLD_WAGER`: **7**
  - `EMPTY_HAND_FIRST`: **6**
  - `COMBO_CONTRACT`: **6**
  - `SURVIVE_ROUNDS`: **6**
  - **Every era contains all 5 objective types (`5/5` per era).**
- **Progression Simulation:** Verified sequential era locks (`antika -> rim -> stredovek -> objavy -> prohibicia`) and full `0..9` linear + optional reachability with zero deadlocks.
- **Disclosed Content Limitation:** `27` unique opponent IDs still serve `50` encounters (`2–3` distinct encounters per secondary NPC with distinct dialogue, gold targets, and modifiers), and `SCORE_RACE` remains 50% of all stops by design as the core Prší race baseline.

---

## 6. Visual and UX Verification

- **Hand-Drawn Card Suits (`Visually Inspected` via `read_file`):** Inspected all 4 regenerated scale comparison sheets (`docs/art_review/assets/suits/{zalud,zelen,cerven,gula}_scale_card_check.png`) at `128px`, `64px`, `32px`, and simulated `VII` card-corner mockups. All 4 suits now render full antique parchment-washed interiors (`crimson` heart wash on `cerven`, `antique gold` bell wash on `gula`), clean linework, and legible `32px` silhouettes without square-filter artifacts. **Production assets in `assets/ui/suits/` remain untouched pending owner approval.**
- **Regional Diorama Lighting (`Visually Inspected`):** Inspected OpenGL 3.3 screenshots (`docs/art_review/assets/pre_merge/1366x768_region_{stredovek,antika,rim,prohibicia}.png` and `1920x1080_region_stredovek.png`). Sunlight, ambient tones, and landmark silhouettes remain balanced and crisp within `<= 2` active lights.
- **Shader-Free Comics (`Verified + Visually Inspected`):** `ComicCutscenePlayer.shader_free_mode = true` renders `0` active shaders (`COMIC_ERA5_INTRO`: `11 -> 0` shaders, `43` dc; `COMIC_ERA2_WIN`: `8 -> 0` shaders, `50` dc), cleanly improving dialogue/caption clarity; `7` underexposed `HIGH`-severity source PNGs (`COMIC_ERA5_INTRO p1/p2`, `COMIC_EPILOGUE_THRONE p1`, etc.) remain queued for human paint-overs.
- **Frozen Tabletop Relics (`Verified`):** All `10 TRELIC_*` assets remain frozen as `Approved` in `docs/art_review/relics/index.md`.
- **Canonical UX & Player Journey (`Verified — 33/33`):** `tools/verify_player_journey_ux.gd` verifies lazy boot -> 4-lesson Tutorial -> Deck Builder -> `GlobalCampaignAtlas2D` (5 eras, `KEY_RIGHT`, locked `rim`) -> Regional landmarks (`ANT_01_ABU_SIMBEL` + `NILE_FLOOD_CYCLE`) -> Progression Bugs 1/2/3 -> Act VI epilogue -> Shop -> `ComicCutscenePlayer` (`0` shaders) -> `UiMotion.set_reduced_motion` -> MP 4-mode isolation. Preserves the canonical **`10 / 15` (`66.7%`)** transformed/replaced `GameplayVisualGrammar` HUD channel count (`16 - 1` numeric equation = `15` eligible channels).

---

## 7. Performance Measurements (`OpenGL 3.3`, `NVIDIA GeForce RTX 4060`)

Measured on fresh isolated profiles via `tools/capture_pre_merge_dual_res.gd` into [`reports/pre_merge/gpu_dual_res_metrics.json`](../pre_merge/gpu_dual_res_metrics.json) (commit `35af0c9`; **zero 3D rendering, mesh batching, shader, or scene layout code changed after `35af0c9`**):

| Scene / View | `1366×768` Draw Calls | `1920×1080` Draw Calls | Target | Load / Boot (`1366` / `1920` ms) | VRAM (`1366` / `1920` MB) | Notes |
|---|---:|---:|---:|---:|---:|---|
| `global_atlas` | `147` | `147` | `< 450` | `1,661` / `2,467` boot | `373.7` / `387.5` | `< 5,000 ms` boot budget met |
| `region_stredovek` | `186` | `186` | `< 450` | `322` / `317` | `406.3` / `425.4` | Batched + multi-mesh foliage |
| `region_antika` | `185` | `185` | `< 450` | `148` / `142` | `406.6` / `425.6` | Nile & ochre desert contrast |
| `region_rim` | `186` | `186` | `< 450` | `165` / `156` | `406.7` / `425.8` | Olive hills + marble monuments |
| `region_objavy` | `166` | `166` | `< 450` | `186` / `192` | `439.6` / `454.6` | Animated lighthouse & pennants |
| `region_prohibicia` | `151` | `151` | `< 450` | `155` / `150` | `439.8` / `454.7` | Lifted slate & night glow |
| `battle_live_ux` | `797` | — (`--maps-only`) | `< 900` | Live post-loader | `682.6` | `152.0 FPS` at capture tick |
| `comic_shader_free_COMIC_ERA5_INTRO` | `43` (`0` shaders) | — | — | — | `218.2` | Down from `44` dc / `11` shaders |
| `comic_shader_free_COMIC_ERA2_WIN` | `50` (`0` shaders) | — | — | — | `281.4` | Down from `52` dc / `8` shaders |

*Honest Benchmark Note:* `gpu_dual_res_metrics.json` reflects static capture-tick frames on `RTX 4060` (transient menu transition `fps` samples `4–12 FPS` occur on initial capture frame while scene draw-call counts remain `147–186`). Multi-minute low-end GPU (iGPU) thermal playtesting was not executed in this environment.

---

## 8. Toolchain Portability Results (`Verified`)

Executed cleanly with `LIALO_INFRA_DIR=''` (`python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env`):
- **Exit Code:** `0` (`[PASS]` across Python `3.14.6`, `PIL`, `numpy`, `git`, `Godot 4.7.2`, all required docs/manifests/setup scripts).
- **Portability:** Verified `optional:no_hardcoded_infra_dep: verified (LIALO_INFRA_DIR=unset)`. `tools/human_art_ingest.py` resolves `REPO_ROOT` dynamically relative to `__file__` instead of hardcoded machine paths.
- **Secret Scan:** `[PASS] secret-scan: 0 leaked credentials found across git-tracked text files.`
- **Graph Index Integrity:** `git diff --stat 5b1be28..HEAD -- graphify-out/` returns **0 files**; earlier `600325c -> 5b1be28` 112k-line diff was confirmed to be JSON compact single-line serialization (`3,752` nodes / `8,772` edges vs `3,253` / `8,437`).

---

## 9. Automated Test Results (Executed After All Code & Art Edits on `2d05ff3`)

All runs executed on Godot `4.7.2.stable` headless under fresh disposable `LIALO_TEST_PROFILE_DIR` scratch directories (never touching real user `%APPDATA%` saves):

| Suite / Runner | Batch | Result / Counts | Exit Code | Status |
|---|---|---|---:|---|
| `tools/run_all_verifiers_headless.gd` *(CORE — 6 checks)* | `q1` | **`6 PASS, 0 FAIL, 0 SKIP, 0 TIMEOUT`** | `0` | Automated Tested |
| `tools/verify_campaign_encounters.gd` *(50-stop validator)* | `q1` | **`695 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_campaign_overhaul.gd` | `q1` | **`215 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_player_journey_ux.gd` | `q1` | **`33 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_campaign_g1.gd` | `q1` | **`PASSED`** (20 stops, lazy clouds, transitions) | `0` | Automated Tested |
| `tools/verify_gameplay_overhaul.gd` | `q1` | **`ALL 7 GROUPS & 6 SCREENSHOTS PASSED`** *(shots skipped headless)* | `0` | Automated Tested |
| `tools/verify_v042_world_identity.gd` | `q2` | **`134 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_v043_player_experience.gd` | `q2` | **`97 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v0431_tutorial_recovery.gd` | `q2` | **`49 passed, 0 failed`** *(plus benign `max_rounds` clamp warnings)* | `0` | Automated Tested |
| `tools/verify_audio_mix.gd` | `q2` | **`26 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v041_mp_integrity.gd` | `q2` | **`22 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_progression_mp.gd` | `q3` | **`ALL CHECKS PASSED`** | `0` | Automated Tested |
| `tools/verify_save_migration.gd` | `q3` | **`12 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v050_phase5_motion.gd` | `q3` | **`175 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_feature_usage_audit.gd` | `q3` | **`FEATURE_USAGE_AUDIT_ALL_PASSED`** | `0` | Automated Tested |
| `tools/verify_engine_30.gd` | `q3` | **`28 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_mp_expansion.gd` | `q4` | **`48 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_v050_character_state.gd` | `q4` | **`147 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v050_presentation_integration.gd` | `q4` | **`46 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_i18n_runtime.gd` | `q4` | **`28 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_i18n_ui.gd` | `q4` | **`46 passed, 0 failed`** (`0` overflow issues across DE/RU/ZH_CN/JA/KO) | `0` | Automated Tested |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | `q3` | **`0` leaked credentials, portable deps OK** | `0` | Automated Tested |
| `tools/verify_master_overhaul.gd` | — | **`confirmed_headless: false`** (`7` obsolete `GhostShroudGLB` expectations vs `25d_multi/theodoric/`) | — | Deferred Intentionally |
| `.NET Contracts` | — | **`N/A`** — Pure GDScript Godot repository (`0` `.csproj` / `.sln` files on disk) | — | Not Applicable |

*(Total across executed suites: **18 Godot headless suites + aggregate CORE runner + Python toolchain scan**, **0 test failures**.)*

---

## 10. Multiplayer Verification Scope

- **Verified (Headless & Authoritative Host Logic):** `verify_v041_mp_integrity.gd` (`22/22`), `verify_mp_expansion.gd` (`48/48`), `verify_progression_mp.gd` (`ALL PASS`), `verify_audio_mix.gd` (MP HUD `JA` locale refresh + 4 seats), `verify_v050_character_state.gd` (`147/147` MP state ownership), and `verify_v050_presentation_integration.gd` (`46/46` MP host event validation) confirm rules parity, `15 SPEC / 10 TRELIC`, authoritative host validation, and `FFA / TEAM_2V2 / KING_OF_TABLE / COOP_RAID` mode separation cleanly.
- **UNVERIFIED:** Real cross-machine **WAN / internet NAT traversal, packet loss, and live multi-client session latency** were NOT tested because only a single local workstation was available.

---

## 11. Outstanding Human Approvals

1. **Merge & Branch Integration Decision:** Explicit owner sign-off required before merging `feat/post-merge-milestone-v051` (or PR #5 / PR #6 / `feat/campaign-overhaul-renaissance`) into `main` (`600325c`).
2. **Card Suits Promotion (`docs/art_review/suits/` -> `assets/ui/suits/`):** Inspect regenerated [`cerven_scale_card_check.png`](../../docs/art_review/assets/suits/cerven_scale_card_check.png), [`gula_scale_card_check.png`](../../docs/art_review/assets/suits/gula_scale_card_check.png), [`zalud_scale_card_check.png`](../../docs/art_review/assets/suits/zalud_scale_card_check.png), and [`zelen_scale_card_check.png`](../../docs/art_review/assets/suits/zelen_scale_card_check.png) and authorize copying into production card assets.
3. **Human Artist Wave 1 & Dark Comic Replacements:** Complete asymmetry/woodcut hand-drawn paint-overs for Wave 1 characters (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `exp_vaelen`, `exp_unnamed_scribe`, `antika_hypatia`, `stredovek_enrico`) and replace the `7` underexposed `HIGH`-severity comic plates (`docs/art_review/comics/shader_free_comparison.md`).
4. **Foreground Desktop Playtest:** Human owner/playtester verification of mouse feel, hover/drag responsiveness, 4-lesson Tutorial cadence, and sustained 50-encounter campaign pacing on an actual Windows build.

---

## 12. Outstanding External Dependencies

- **Steamworks Partner Onboarding:** Pending Steam AppID registration, tax verification, and native GodotSteam GDExtension binaries. Local untracked drafts (`scripts/core/steam_service.gd`, `tools/verify_steam_service.gd`) remain intentionally excluded from git.
- **Cross-Machine WAN / Second Host:** Needed to verify real internet `LIALO://` peer connections outside localhost/headless checks.
- **GitHub CLI (`gh`):** Not installed locally; remote branch status (`main` `600325c`, PR #5 `5b1be28`, PR #6 `aa905ea`, `feat/campaign-overhaul-renaissance` `908dc9e`) was checked directly via Git rather than `gh pr checks`.

---

## 13. Known Limitations

- **Verified:** Code logic across `50` encounters, progression persistence (`city_stars`, tutorial isolation, optional-stop advance, boss replay/Ascension), `18` automated headless suites, `33` UX journey checks, portable toolchain scan, `cerven`/`gula` suit review candidates, and `RTX 4060` OpenGL 3.3 dual-resolution draw calls/load times (`35af0c9`).
- **Implemented but Not Independently Verified:** Multi-hour full campaign playtest from Encounter 1 to Act VI epilogue in a live desktop window; behavior on low-end Intel/AMD integrated GPUs (`35af0c9` ran on `RTX 4060`).
- **Requires Human Approval:** Production card-suit swap, character/comic artist waves, subjective audio/combat pacing feel, and `main` merge authorization.
- **Blocked by External Dependency:** Steamworks Partner integration and WAN multiplayer verification.
- **Deferred Intentionally:** `verify_master_overhaul.gd` (7 obsolete `GhostShroudGLB` assertions), Wave 2 core character woodcut hatching (`docs/art_review/characters/index.md`), and local untracked `.tmp_test_prof_check/` / `*.uid` files left outside git staging.

---

## 14. Merge-Readiness Decision

**Verdict: `READY FOR OWNER REVIEW`** *(Do NOT merge automatically into `main`.)*

Technologically, `feat/post-merge-milestone-v051` resolves every discovered campaign progression soft-lock and save-key regression, validates all `50` encounters (`695/695`), passes all `18` executed automated verification suites without failures, passes `verify_toolchain.py --secret-scan --fresh-env`, satisfies `< 450` map / `< 900` battle draw calls and `< 5s` cold boot on OpenGL 3.3 (`RTX 4060`), and preserves frozen tabletop relics and production artwork untouched. Remaining merge prerequisites belong strictly to human product governance: foreground desktop playtesting and owner visual sign-off on suit promotion and art review queues.
