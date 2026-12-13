# LIALO `feat/campaign-overhaul-renaissance` — Final Pre-Merge Readiness Assessment

**Branch Under Review:** `feat/campaign-overhaul-renaissance`  
**Base Branches:** `fix/performance-release-jan-2027` (`5b1be28`) + `art/human-artist-review-gallery` (`aa905ea`)  
**Target Main Branch (`UNTOUCHED`):** `main` (`600325c`)  
**Overall Gate Decision:** **CONDITIONAL `GO FOR OWNER REVIEW`** *(Code & technical OpenGL 3.3 verification ready for PR inspection; do **not** auto-merge to `main` until owner foreground playtest + art gallery sign-off)*

---

## 1. Verification Evidence Ledger

### A. Verified After Final Code Edits (Current Working Tree)
| Suite / Check | Scope | Result | Mode & Profile |
|---|---|---|---|
| `tools/verify_campaign_overhaul.gd` | 50 encounters, `CampaignEncounterAtlas`, `v250` save migration, all 5 regional maps (`RegionMap25D` + `RegionalEnvDiorama25D` + `PirateOceanMap3D`), direct `activate_landmark`, keyboard nav, `MusicDirector` (12 audio assets), `ComicCutscenePlayer` (`shader_free_mode=true`, 0 shaders), 29-char asymmetry JSON, canonical `15`-channel UX metric consistency | **`215 passed, 0 failed`** (`exit 0`) | Headless, isolated `LIALO_TEST_PROFILE_DIR` |
| `tools/verify_v042_world_identity.gd` | Legacy/era identity, characters, world stops, relics parity | **`134 passed, 0 failed`** (`exit 0`) | Headless, isolated `LIALO_TEST_PROFILE_DIR` |
| `tools/capture_pre_merge_dual_res.gd` (`1366×768` & `1920×1080`) | Real windowed OpenGL 3.3 RTX 4060 captures: `global_atlas`, all `5` regional maps at both resolutions, post-loader `battle_live_ux`, `COMIC_ERA5_INTRO` & `COMIC_ERA2_WIN` Shader-On vs Shader-Free A/B | **`exit 0` (`RES_1366=0`, `RES_1920=0`)**, **all `5` regional maps `151–186` dc (`< 450`)**, battle `809` dc (`< 900`), comics `0` shaders in shader-free mode | Real OpenGL 3.3 GPU renderer, PNGs visually inspected via `read_file` |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | Fresh-machine env (`LIALO_INFRA_DIR=""`), credential/secret scan | **`exit 0` (`0` leaked secrets)** | Python CLI |

### B. Earlier Post-`db65080` Regressions (Unchanged Subsystems Since `db65080`)
- `tools/verify_v043_player_experience.gd`: **`97/97 PASS`**
- `tools/verify_audio_mix.gd`: **`26/26 PASS`**
- `tools/verify_v041_mp_integrity.gd`: **`22/22 PASS`**
- `tools/verify_v0431_tutorial_recovery.gd`: **`49/49 PASS`**
- `tools/verify_v050_phase5_motion.gd`: **`175/175 PASS`**
- `tools/verify_power_25d_p2b.gd` & `tools/verify_feature_usage_audit.gd`: **`PASS`**

*(Note: Map/landmark rendering optimizations in Phase 6 only touched `scripts/ui/regional_env_diorama_25d.gd`, `scripts/ui/regional_map_25d.gd`, and `scripts/ui/pirate_ocean_map_3d.gd`; battle/audio/multiplayer/tutorial core scripts were untouched after `db65080`, and `verify_campaign_overhaul.gd` + `verify_v042_world_identity.gd` re-ran and passed cleanly after the final edit.)*

### C. Known / Pre-Existing & Non-Automated Categories
- **Human Foreground Playtest:** **NOT YET EXECUTED** by the owner/playtesters on desktop (`Unverified` for subjective combat/map mouse-feel cadence across all 50 encounters).
- **Human Art Replacements:** **STAGED FOR OWNER REVIEW ONLY** — zero production PNGs in `assets/characters/` or `assets/comics/` were overwritten; dark comic plates and symmetrical character rigs await artist paint-over selection in `docs/art_review/`.
- **Pre-Existing `tools/verify_campaign_g1.gd:95`:** Fails only at line 95 (`era_storm_clouds == 5` check) due to PR #5's intentional lazy `_ensure_world_3d()` boot (`1.96s–2.19s` cold lobby boot preserved).
- **Local WIP Outside Branch Scope (Untracked, Excluded from Commits):** `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` remain untouched in the working tree.

---

## 2. Pre-Merge Checklist Before `main` Merge Approval

1. Review visually inspected screenshots in `docs/art_review/assets/pre_merge/` and 3-column comic/character sheets in `docs/art_review/`.
2. Approve keeping `ComicCutscenePlayer.shader_free_mode = true` as the production default while queuing the `7` `HIGH`-severity comic plates + Wave 1 character rigs (`exp_vaelen`, `exp_unnamed_scribe`, `exp_zdislava`, `exp_tommy_twohats`, `antika_hypatia`, `stredovek_enrico`) for human artwork.
3. Run a short human desktop playtest covering `GlobalCampaignAtlas2D -> RegionalMap25D -> BattleTable3D -> COMIC_ERA2_WIN` before merging PRs `#5` and `feat/campaign-overhaul-renaissance`.
