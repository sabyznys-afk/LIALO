# LIALO Campaign Overhaul — Production Status Tracker

**Branch:** `feat/campaign-overhaul-renaissance`  
**Base Performance Baseline:** `fix/performance-release-jan-2027` (`5b1be28`)  
**Imported Art Gallery Base:** `art/human-artist-review-gallery` (`aa905ea`)  
**Public `main`:** Untouched at `600325c`

---

## Phase Progress Dashboard

| Phase | Description | Status | Commit | Key Verification Evidence |
|---|---|---|---|---|
| **Phase 0** | Full Production Audit & Baseline Reports + PR #6 Import | **Complete** | `f99d048` | `tools/audit_campaign_overhaul_baseline.py` -> `reports/campaign_overhaul/baseline_audit.json` (`exit 0`) |
| **Phases 1–2** | Two-Level Map (`GlobalCampaignAtlas2D` + `RegionalEnvDiorama25D` + `RegionalMap25D` + `PirateOceanMap3D`) & 50-Encounter Campaign (`CampaignEncounterAtlas` + lossless `v250` save migration) | **Complete** | `79ede16` + final polish | `tools/verify_campaign_overhaul.gd` (**190/190 PASS**), `tools/verify_v042_world_identity.gd` (**134/134 PASS**), OpenGL 3.3 GPU captures inspected |
| **Phase 3** | Gameplay UX Overhaul (`GameplayVisualGrammar` procedural woodcut pictograms: **10/15 = 66.7%** visually replaced/transformed, **9/15 = 60.0%** prose-replaced; canonical `15`-channel methodology) | **Complete** | `a63373c` + `db65080` | `tools/verify_v0431_tutorial_recovery.gd` (**49/49 PASS**), `tools/verify_v050_phase5_motion.gd` (**175/175 PASS**), canonical metric check `[213..215]` |
| **Phases 4–6** | `MusicDirector` (all 11 owner `bgm_*.mp3` + `amb_tavern.wav`), `shader_free_mode = true` comic mode (`0` shaders) + `12`-panel brightness audit, expanded GitHub Art Review Gallery (`29/29` chars asymmetry-audited, `6` maps, Frozen Tabletop Relics lock) | **Complete** | `0f2fd9b` + `db65080` | `tools/verify_audio_mix.gd` (**26/26 PASS**), `tools/verify_v043_player_experience.gd` (**97/97 PASS**), `tools/audit_character_asymmetry.py` (`29/29`), `tools/audit_comic_shader_free_and_correct.py` (`12` panels) |
| **Phase 7** | Portable Mandatory Shared AI Toolchain (`LIALO_INFRA_DIR` optional, `-InstallPythonDeps` vs `[VERIFY-ONLY MODE]`, `--secret-scan --fresh-env`) & clean `graphify-out/` diff (`0` files vs `5b1be28`) | **Complete** | `862df9e` + `db65080` | `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` (`0` leaked secrets, `exit 0`) |
| **Phase 8 + Pre-Merge Sprint** | Sculpted 2.5D regional worlds (`151–186` dc `< 450`), direct interactive landmarks (no generic circular pins), ship/island & GLB Monument batching, dual-res (`1366×768` & `1920×1080`) OpenGL 3.3 verification, and `6` Pre-Merge Reports | **Complete** | Pre-Merge final commit | `tools/verify_campaign_overhaul.gd` (**215/215 PASS**), `tools/verify_v042_world_identity.gd` (**134/134 PASS**), `reports/pre_merge/gpu_dual_res_metrics.json` & all `1366×768`/`1920×1080` PNGs inspected |

---

## Consolidated OpenGL 3.3 GPU Metrics (`1366×768` & `1920×1080`, NVIDIA GeForce RTX 4060)

Recorded in [`reports/pre_merge/gpu_dual_res_metrics.json`](../pre_merge/gpu_dual_res_metrics.json) (`boot_ms = 2,189 ms` @ `1366×768`, `1,964 ms` @ `1920×1080`):

| Scene | Draw Calls (`1366` / `1920`) | Load Time (`1366` / `1920` ms) | Nodes | VRAM (`1366` / `1920` MB) | Notes |
|---|---:|---:|---:|---:|---|
| `global_atlas` (`2D`) | `147` / `147` | `2,189` / `1,964` boot | `1,332` | `404.1` / `407.9` | Under `450` dc target & `< 5s` boot target |
| `region_stredovek` (`2.5D`) | `186` / `186` | `624` / `1,956` | `1,531` | `436.8` / `451.8` | Lead sculpted 2.5D benchmark + 3-tier `MultiMesh` forest + 10 unique landmarks |
| `region_antika` (`2.5D`) | `185` / `185` | `333` / `275` | `1,522` | `437.0` / `452.1` | `<= 2` active lights; under `450` dc target |
| `region_rim` (`2.5D`) | `186` / `186` | `299` / `455` | `1,521` | `437.2` / `452.2` | Batched `MonumentStatic` + `landmark_rim.glb` (`-74.6%` vs `731` pre-batch) |
| `region_objavy` (`3D Ocean`) | `166` / `166` | `437` / `552` | `1,670` | `466.0` / `481.0` | Batched ocean props, ships & Port Royal (`-84.5%` vs `1,074` baseline); rotating lighthouse preserved |
| `region_prohibicia` (`2.5D`) | `151` / `151` | `405` / `293` | `1,669` | `466.2` / `481.1` | Boss badge anti-overlap verified cleanly at `1366×768` |
| `battle_live_ux` (`3D + HUD`) | `809` | Live post-loader | `3,087` | `714.7` | Live `BattleTable3D` + `GameplayVisualGrammar` HUD (`74.0 FPS` at capture; `< 900` dc target) |
| `comic_shader_on` (`ERA5` / `ERA2_WIN`) | `44` / `68` | — | `103` / `86` | `248.7` / `311.9` | `11` / `8` active shaders |
| `comic_shader_free` (`ERA5` / `ERA2_WIN`) | `43` / `50` | — | `98` / `82` | `248.7` / `311.9` | **`0` active shaders** (recommended default; dark `ERA5` source plate flagged for human art redo) |

**Pre-Merge Suite Index (`reports/pre_merge/`):** [EXECUTIVE_REPAIR_REPORT.md](../pre_merge/EXECUTIVE_REPAIR_REPORT.md) · [MAP_INTERACTION_REVIEW.md](../pre_merge/MAP_INTERACTION_REVIEW.md) · [COMIC_SHADER_FREE_COMPARISON.md](../pre_merge/COMIC_SHADER_FREE_COMPARISON.md) · [CHARACTER_ASYMMETRY_AUDIT.md](../pre_merge/CHARACTER_ASYMMETRY_AUDIT.md) · [TOOLCHAIN_PORTABILITY_REPORT.md](../pre_merge/TOOLCHAIN_PORTABILITY_REPORT.md) · [FINAL_MERGE_READINESS.md](../pre_merge/FINAL_MERGE_READINESS.md)

---

## Remaining Open Items (Honest Accounting)

1. **`tools/verify_campaign_g1.gd:95` Legacy Boot Check:** Fails only at line 95 (`Expected 5 era_storm_clouds, got 0`) because PR #5 deferred `_build_3d_world()` lazily out of `_ready()` to keep `MainLobby` boot under 5 seconds (`1.96s–2.19s` observed).
2. **Human Art Paintovers (Staged, Non-Destructive):** `7` `HIGH`-severity comic plates and flagged character rigs (`exp_vaelen`, `exp_unnamed_scribe`, `exp_zdislava`, `exp_tommy_twohats`, `antika_hypatia`, `stredovek_enrico`, etc.) remain staged in `docs/art_review/` for owner & artist sign-off; production PNGs untouched and Tabletop Relics remain locked (`Approved`).
3. **Live Foreground Human Playtest:** Not yet executed end-to-end by a human player across all 50 encounters in foreground desktop execution.
