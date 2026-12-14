# LIALO — Complete Campaign Integration, Merge & Post-Merge Validation Report

**Date:** 2026-12-14  
**Target Branch:** `main`  
**Pre-Merge `main` SHA:** `600325cdca41e9484b2468cbc1a523a08df82a98`  
**Recoverable Backup Ref:** `backup/pre-campaign-merge-600325c` (`600325c`)  
**Integration Branch:** `integration/campaign-overhaul-main`  
**Post-Merge `main` SHA:** `bbfb7f95b0097b7be5a1ac46700464ca41630431` *(plus this final report & showcase commit)*  
**Engine / GPU Test Rig:** Godot `4.7.2.stable`, `GL Compatibility / OpenGL 3.3`, Windows x64, `NVIDIA GeForce RTX 4060` (`610.88`)

---

## 1. Git Integration Audit & Merge Provenance

### Branch Ancestry & De-Duplication Audit
Before merging, all remote branches and tags were fetched (`git fetch --all --prune --tags`) and verified against the commit graph:
1. **`origin/main` (`600325c`):** Baseline release state.
2. **PR #5 — `fix/performance-release-jan-2027` (`5b1be28`):** `1` commit ahead of `main` (`600325c` is direct ancestor). Merged first onto `integration/campaign-overhaul-main` (`de60d4a`).
3. **PR #6 — `art/human-artist-review-gallery` (`aa905ea`):** `1` commit ahead of `main` (`72` files). Diff audit against `feat/campaign-overhaul-renaissance` (`908dc9e`) confirmed **68/72 files are byte-for-byte identical** and the remaining **4 files** (`docs/art_review/README.md`, `characters/index.md`, `maps/index.md`, `metadata/asset_manifest.json`) are **expanded Phase 4–6 versions** already imported in `908dc9e`. **Not double-merged.**
4. **`feat/campaign-overhaul-renaissance` (`908dc9e`):** `9` commits ahead of `5b1be28` (`f99d048`, `79ede16`, `a63373c`, `0f2fd9b`, `862df9e`, `54a50e1`, `a8b3b3d`, `db65080`, `908dc9e`). **0 deleted files**, **0 renamed files** vs `main`. Merged cleanly in dependency order (`949d6c8`), then merged onto `main` (`bbfb7f9`).
5. **Excluded Unrelated Branches:** `future-update` (`5c53667`), `feat/post-merge-milestone-v051` (`7f493e9`), `promo/v051-final-videos`, and `backup/*` were intentionally excluded.

### Exact Integrated Commits
- `de60d4a`: `merge: integrate PR #5 fix/performance-release-jan-2027 (5b1be28)`
- `949d6c8`: `merge: integrate feat/campaign-overhaul-renaissance (908dc9e) incl. PR #6 art gallery`
- `bbfb7f9`: `merge: integrate LIALO Campaign Overhaul, PR #5 Performance, and PR #6 Art Review Gallery into main`

---

## 2. Integrated Systems & Campaign Features Verified

| System | Key Files | Verified Functionality |
|---|---|---|
| **Global Campaign Atlas (2D)** | `scripts/ui/global_campaign_atlas_2d.gd`, `scripts/downpour_root.gd` | Illustrated 2D historical atlas linking all 5 eras, completion progress (`0–50`), seal status, and smooth transition into each regional map (`147` dc). |
| **5 Regional Environments (2.5D & 3D)** | `scripts/ui/regional_env_diorama_25d.gd`, `scripts/ui/regional_map_25d.gd`, `scripts/ui/pirate_ocean_map_3d.gd`, `scripts/core/mesh_batch_helper.gd` | Sculpted 2.5D terrain & landmarks for **Ancient Egypt** (`185` dc), **Imperial Rome** (`186` dc), **Medieval Bohemia** (`186` dc), **Prohibition Chicago** (`151` dc), and batched **Age of Piracy 3D Ocean** (`166` dc) with direct clickable landmarks (`activate_landmark`) and keyboard nav. |
| **50-Encounter Progression & Save v250** | `scripts/campaign/campaign_encounter_atlas.gd`, `scripts/lialo_catalog.gd`, `scripts/core/save_store.gd` | `5 × 10 = 50` unique encounters (duels, tactical trials, side contracts, events, elites, era bosses) with lossless `campaign_atlas_version = 250` save migration preserving legacy `ERA_STAGES`. |
| **Gameplay Visual Grammar** | `scripts/ui/gameplay_visual_grammar.gd`, `scripts/battle_table_3d.gd` | Woodcut HUD pictograms replacing `>= 60%` of battle prose banners while preserving tooltips & Reduced Motion. |
| **Campaign Music & Comic Clarity** | `scripts/core/music_director.gd`, `scripts/ui/comic_cutscene_player.gd` | Era-specific non-repeating pools across all 11 `bgm_*.mp3` + `amb_tavern.wav`; `shader_free_mode = true` comic playback (`0` shaders). |
| **Art Review Gallery & Toolchain** | `docs/art_review/`, `docs/development/AI_TOOLCHAIN*.md`, `tools/ai_toolchain/` | Expanded 29-char asymmetry audit, 6 map reviews, frozen Tabletop Relics lock, human-art ingestion, secret-scan gate. |

---

## 3. Automated Validation & Regression Results

All headless tests ran with isolated `LIALO_TEST_PROFILE_DIR` on Godot `4.7.2.stable`:

| Suite / Tool | Result | Scope & Notes |
|---|---|---|
| `tools/verify_campaign_overhaul.gd` | **`215 passed, 0 failed`** (`EXIT=0`) | 50 encounters, `CampaignEncounterAtlas`, `v250` save migration, all 5 regional maps, `MusicDirector`, `ComicCutscenePlayer`, 29-char asymmetry, UX metric parity |
| `tools/verify_v042_world_identity.gd` | **`134 passed, 0 failed`** (`EXIT=0`) | Era identity, characters, world stops, relics parity |
| `tools/verify_v050_phase5_motion.gd` | **`175 passed, 0 failed`** (`EXIT=0`) | `UiMotion`, Reduced Motion, MP parity, Lobby calm mode |
| `tools/verify_v043_player_experience.gd` | **`97 passed, 0 failed`** (`EXIT=0`) | Player experience UX & progression |
| `tools/verify_v0431_tutorial_recovery.gd` | **`49 passed, 0 failed`** (`EXIT=0`) | 4 Tutorial lessons + clean Practice Duel |
| `tools/verify_audio_mix.gd` | **`26 passed, 0 failed`** (`EXIT=0`) | 5-bus audio mixer & MP 4-seat arena HUD |
| `tools/verify_v041_mp_integrity.gd` | **`22 passed, 0 failed`** (`EXIT=0`) | Multiplayer authority & transport integrity |
| `tools/verify_feature_usage_audit.gd` | **`ALL PASSED`** (`EXIT=0`) | 20 stops, 17 modifiers, 20 Power Cards, 13 relics, 10 locales, Save v3 |
| `tools/verify_i18n.py --require-all-10` | **`ALL PASSED`** (`EXIT=0`) | `3,250` keys × 10 locales, 100% parity & glyph coverage |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | **`EXIT=0` (`0` secrets)** | Fresh-machine toolchain & secret scan |
| `tools/capture_pre_merge_dual_res.gd --w=1366 --h=768` | **`EXIT=0`** | Real RTX 4060 OpenGL 3.3 pass: `147–186` dc maps (`< 450`), `787` dc battle (`< 900`) |
| `tools/verify_campaign_g1.gd` *(Legacy)* | `1 error at line 95` (`EXIT=1`) | **Expected legacy behavior:** line 95 checks `era_storm_clouds.size() == 5` immediately after `MainScene.instantiate()`, whereas PR #5 deferred `_build_3d_world()` lazily to `_ensure_world_3d()` (`scripts/downpour_root.gd:1352`) to keep cold boot `< 5s` (`1.65s` measured on `main`). |

---

## 4. Live Post-Merge Showcase & Performance (`main` @ `bbfb7f9`)

Executed `tools/capture_campaign_integration_showcase.gd` on `main` (`--rendering-driver opengl3`, NVIDIA GeForce RTX 4060, `3440×1440` windowed ultrawide, `1,653 ms` cold boot):

| Screen / Transition | Draw Calls | VRAM (MB) | Capture File (`reports/campaign_integration/showcase/`) |
|---|---:|---:|---|
| Main Tavern Lobby | `19` | `430.7` | `01_main_lobby.png` |
| Global Campaign Atlas (5 Eras) | `147` | `469.1` | `02_global_atlas.png` |
| I. Ancient Egypt (2.5D) | `185` | `530.4` | `03_egypt_25d.png` |
| II. Imperial Rome (2.5D) | `186` | `530.6` | `04_rome_25d.png` |
| III. Medieval Bohemia (2.5D) | `186` | `531.1` | `05_bohemia_25d.png` |
| IV. Age of Piracy (3D Ocean) | `166` | `568.9` | `06_pirates_3d_ocean.png` |
| V. Prohibition Chicago (2.5D) | `151` | `568.9` | `07_chicago_25d.png` |
| Encounter Selection (`Kutná Hora Loft`) | `186` | `568.9` | `08_encounter_selection.png` |
| Live Gameplay Transition (`BattleTable3D`) | `1,054` *(65 FPS)* | `941.9` | `09_live_gameplay_transition.png` + `campaign_live_transition.mp4` |

- **Post-Merge SaveStore v250 Persistence Verified:** `{"antika_completed_count": 10, "reloaded_atlas_version": 250, "save_ok": true, "stredovek_encounter_idx": 5}`.

---

## 5. Known Remaining Limitations & Untested Scope

1. **Human Foreground Playtest:** Automated headless suites and live OpenGL 3.3 transition captures are verified, but a full human desktop playtest across all 50 encounters has not yet been played end-to-end by a human tester.
2. **Staged Human Art Paintovers (`docs/art_review/`):** Flagged high-symmetry character rigs and `7` `HIGH`-severity dark comic plates remain staged for human artist paintovers; production PNGs were left intact.
3. **Legacy `tools/verify_campaign_g1.gd:95`:** Remains unpatched as a legacy pre-lazy-boot assertion (documented above).
4. **Local Untracked WIP Outside Merge:** `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` remain untracked in the local workspace outside `main`.
